local util = require("lib.util")

local ui = {}

-- FoxyOS 19: every device, not only the Pocket, draws its pages this way: a
-- plain header with the way back in front of the title, and messages that go
-- along the top instead of stopping everything.
local phoneStyle = true
local idleTimeoutMs
local idleHandler
local lastActivityMs = util.nowMs()
local idleHandling = false
local backgroundIntervalMs
local backgroundHandler
local backgroundRunning = false
local lastBackgroundMs = util.nowMs()

ui.theme = {
    background = colors.black,
    panel = colors.gray,
    panelAlt = colors.lightGray,
    ink = colors.white,
    muted = colors.lightGray,
    accent = colors.orange,
    accentDark = colors.brown,
    accentInk = colors.black,
    success = colors.lime,
    danger = colors.red,
    -- Yellow since 12.0: orange is the main colour now, and a warning that
    -- looks like a highlight is not a warning.
    warning = colors.yellow,
    shadow = colors.gray,
}

-- The FoxyOS palette, 19 ------------------------------------------------------------------
-- ComputerCraft has sixteen colours, but a program may say what each of them
-- is. These are FoxyOS's: a background that is nearly black, a slate for
-- what sits on it, a soft grey for the small print, and clean colours that
-- belong together. A screen gets them the first time anything is drawn on it.
ui.PALETTE = {
    [colors.white] = 0xF5F6F8, [colors.orange] = 0xFF9345, [colors.magenta] = 0xC45BD9,
    [colors.lightBlue] = 0x74B9FF, [colors.yellow] = 0xFFD166, [colors.lime] = 0x4CD486,
    [colors.pink] = 0xFF8FB3, [colors.gray] = 0x272E3B, [colors.lightGray] = 0x8E99AD,
    [colors.cyan] = 0x35C2C9, [colors.purple] = 0x8B6CFF, [colors.blue] = 0x3B7DDD,
    [colors.brown] = 0xA65A27, [colors.green] = 0x2C9A5E, [colors.red] = 0xF0525F,
    [colors.black] = 0x10131A,
}
function ui.usePalette(target)
    local set = target.setPaletteColour or target.setPaletteColor
    if type(set) ~= "function" then return false end
    for color, rgb in pairs(ui.PALETTE) do pcall(set, color, rgb) end
    return true
end

-- The colours a screen had, for when FoxyOS leaves it.
function ui.restorePalette(target)
    target = target or term.current()
    local set = target.setPaletteColour or target.setPaletteColor
    local native = type(term) == "table" and (term.nativePaletteColour or term.nativePaletteColor)
    if type(set) ~= "function" or type(native) ~= "function" then return end
    for color in pairs(ui.PALETTE) do pcall(function() set(color, native(color)) end) end
end

-- Writing that reads on a colour: white on the dark ones, black on the rest.
function ui.inkOn(color)
    if color == colors.purple or color == colors.blue or color == colors.red
        or color == colors.green or color == colors.brown
        or color == colors.gray or color == colors.black then
        return colors.white
    end
    return colors.black
end

-- Main colour, 12.0 ----------------------------------------------------------------
-- Every device but the Bank and its Vault picks one, in its setup or its
-- settings, and everything accented follows it: tabs, buttons, headers.
-- Orange by default, like the fox. `dark` is the partner a filled button
-- uses, so white writing on it still reads.
ui.MAIN_COLORS = {
    { id = "orange", label = "Orange", color = colors.orange, dark = colors.brown },
    { id = "red", label = "Red", color = colors.red, dark = colors.brown },
    { id = "pink", label = "Pink", color = colors.pink, dark = colors.magenta },
    { id = "magenta", label = "Magenta", color = colors.magenta, dark = colors.purple },
    { id = "purple", label = "Purple", color = colors.purple, dark = colors.purple },
    { id = "blue", label = "Blue", color = colors.blue, dark = colors.blue },
    { id = "lightBlue", label = "Sky", color = colors.lightBlue, dark = colors.blue },
    { id = "cyan", label = "Cyan", color = colors.cyan, dark = colors.blue },
    { id = "green", label = "Green", color = colors.green, dark = colors.green },
    { id = "lime", label = "Lime", color = colors.lime, dark = colors.green },
    { id = "yellow", label = "Yellow", color = colors.yellow, dark = colors.brown },
}
ui.mainColor = "orange"

local function mainColorEntry(id)
    for _, entry in ipairs(ui.MAIN_COLORS) do
        if entry.id == id then return entry end
    end
    return nil
end

-- Makes `id` the colour everything is drawn in. Unknown ids are ignored.
function ui.setMainColor(id)
    local entry = mainColorEntry(id)
    if not entry then return false end
    ui.mainColor = entry.id
    ui.theme.accent = entry.color
    ui.theme.accentDark = entry.dark
    ui.theme.accentInk = ui.inkOn(entry.color)
    return true
end

local function mainColorFile(root)
    return fs.combine(root or "/pumpe", "main_color.dat")
end

-- Whether this device has chosen yet: setup asks once, and only then.
function ui.hasMainColor(root)
    return fs.exists(mainColorFile(root))
end

-- Loads this device's choice from beside its program, and uses it.
function ui.useMainColor(root)
    local saved = util.loadTable(mainColorFile(root), {})
    if not ui.setMainColor(saved.color) then ui.setMainColor("orange") end
    return ui.mainColor
end

function ui.saveMainColor(root, id)
    if not ui.setMainColor(id) then return false end
    pcall(util.saveTable, mainColorFile(root), { color = ui.mainColor })
    return true
end

function ui.usePhoneStyle(enabled)
    phoneStyle = enabled == true
end

function ui.noteActivity()
    lastActivityMs = util.nowMs()
end

function ui.idleForMs()
    return math.max(0, util.nowMs() - lastActivityMs)
end

function ui.setIdleLock(seconds, handler)
    seconds = tonumber(seconds)
    if not seconds or seconds <= 0 or type(handler) ~= "function" then
        idleTimeoutMs, idleHandler = nil, nil
        return
    end
    idleTimeoutMs = seconds * 1000
    idleHandler = handler
    ui.noteActivity()
end

-- A hook every Scene:wait polls, whatever screen is open. Urgent Contact uses
-- it so an incoming call reaches the user from anywhere, the same way the
-- idle lock already takes over from anywhere. The handler returns true when
-- it painted over the screen, and the caller is woken so it redraws.
function ui.setBackgroundTask(seconds, handler)
    seconds = tonumber(seconds)
    if not seconds or seconds <= 0 or type(handler) ~= "function" then
        backgroundIntervalMs, backgroundHandler = nil, nil
        return
    end
    backgroundIntervalMs = seconds * 1000
    backgroundHandler = handler
    lastBackgroundMs = util.nowMs()
end

-- FoxyOS 18, the Pocket Desktop: several screens wait at once, one in each
-- window, and only the one in front runs the background task -- a banner, a
-- call -- and the idle lock, so neither lands in a window nobody can see.
-- nil, the default: every screen, as before.
local foreground
function ui.setForeground(target)
    foreground = target
end

local function inFront(target)
    return foreground == nil or foreground == target
end

-- And an app's tabs down a sidebar beside its window instead of a bar along
-- the bottom. The desktop names the screens that have one: spec.width, and
-- spec.open() -> the surface to draw it on and where on that surface the
-- screen's own top left corner is -- or nil for none after all.
local sidebars = setmetatable({}, { __mode = "k" })
function ui.setSidebar(target, spec)
    if target then sidebars[target] = type(spec) == "table" and spec or nil end
end

local function keyBindings(entries)
    local bindings = {}
    if type(keys) ~= "table" then return bindings end
    for keyName, action in pairs(entries or {}) do
        local keyCode = keys[keyName]
        if type(keyCode) == "number" then bindings[keyCode] = action end
    end
    return bindings
end

local function surface(target)
    return target or term.current()
end

-- FoxyOS 16: Interactive Notifications. A banner held over the top of the
-- screen, with buttons of its own, while whatever is open keeps working
-- under it: every Scene:wait on its screen draws it last, a tap on one of
-- its buttons goes to it rather than to the screen, a tap elsewhere on it
-- does nothing, and a tap anywhere else goes to the screen as usual.
-- spec: target, top, bottom (the rows it covers), draw(target), buttons
-- ({ id, x1, y1, x2, y2 }), tap(id) -- run in the wait, which then wakes
-- its screen to redraw. nil takes it down.
local overlay
function ui.setOverlay(spec)
    overlay = type(spec) == "table" and spec or nil
    if overlay then overlay.target = surface(overlay.target) end
end

function ui.overlay() return overlay end


function ui.size(target)
    return surface(target).getSize()
end

function ui.isColor(target)
    return surface(target).isColor()
end

-- FoxyOS 19: what colour is behind each cell. A screen cannot be asked, so
-- text drawn without a background of its own took whatever was painted last,
-- anywhere: white on pink, grey on blue, a heading the colour of its own
-- bar. Everything drawn here is remembered, screen by screen, and text with
-- no background is drawn on what is really behind it.
local painted = setmetatable({}, { __mode = "k" })
local function paintOf(target)
    local paint = painted[target]
    if not paint then
        paint = { base = ui.theme.background, rows = {} }
        painted[target] = paint
        ui.usePalette(target)
    end
    return paint
end
local function remember(target, x, y, width, color)
    local rows = paintOf(target).rows
    local row = rows[y]
    if not row then
        row = {}
        rows[y] = row
    end
    for column = x, x + width - 1 do row[column] = color end
end

-- The colour behind a cell.
function ui.behind(target, x, y)
    local paint = paintOf(surface(target))
    local row = paint.rows[y]
    return row and row[x] or paint.base
end

function ui.clear(target, background)
    target = surface(target)
    paintOf(target)
    target.setBackgroundColor(background or ui.theme.background)
    target.setTextColor(ui.theme.ink)
    target.clear()
    target.setCursorPos(1, 1)
    painted[target] = { base = background or ui.theme.background, rows = {} }
    ui.forgetHeader(target)
end

function ui.fill(target, x, y, width, height, background, character)
    target = surface(target)
    local sw, sh = target.getSize()
    x, y = math.floor(x), math.floor(y)
    width = math.max(0, math.min(math.floor(width), sw - x + 1))
    height = math.max(0, math.min(math.floor(height), sh - y + 1))
    if width <= 0 or height <= 0 then return end
    target.setBackgroundColor(background)
    local line = string.rep(character or " ", width)
    for row = y, y + height - 1 do
        if row >= 1 and row <= sh then
            target.setCursorPos(math.max(1, x), row)
            target.write(line)
            remember(target, math.max(1, x), row, width, background)
        end
    end
end

function ui.text(target, x, y, value, foreground, background, maxWidth)
    target = surface(target)
    local sw, sh = target.getSize()
    if y < 1 or y > sh or x > sw then return end
    value = tostring(value or "")
    if maxWidth then value = value:sub(1, math.max(0, maxWidth)) end
    if x < 1 then
        value = value:sub(2 - x)
        x = 1
    end
    if #value > sw - x + 1 then value = value:sub(1, sw - x + 1) end
    x, y = math.floor(x), math.floor(y)
    target.setTextColor(foreground or ui.theme.ink)
    if background then
        target.setBackgroundColor(background)
        target.setCursorPos(x, y)
        target.write(value)
        remember(target, x, y, #value, background)
        return
    end
    local at = 1
    while at <= #value do
        local color, last = ui.behind(target, x + at - 1, y), at
        while last < #value and ui.behind(target, x + last, y) == color do last = last + 1 end
        target.setBackgroundColor(color)
        target.setCursorPos(x + at - 1, y)
        target.write(value:sub(at, last))
        at = last + 1
    end
end

-- Shapes, FoxyOS 19 ------------------------------------------------------------------------
-- ComputerCraft's block characters split a cell into 2x3 pixels, which is
-- enough to round a corner by one of them. `pixels` is the six, top left to
-- bottom right, true where `color` goes; the rest is what is behind.
local BLOCK_BITS = { 1, 2, 4, 8, 16 }
local function block(target, x, y, pixels, color)
    local sw, sh = target.getSize()
    if x < 1 or y < 1 or x > sw or y > sh then return end
    local behind = ui.behind(target, x, y)
    -- The bottom right pixel is always the background colour of the cell.
    local fore, back = color, behind
    if pixels[6] then fore, back = behind, color end
    local code = 128
    for index = 1, 5 do
        if (pixels[index] == true) ~= (pixels[6] == true) then code = code + BLOCK_BITS[index] end
    end
    target.setCursorPos(x, y)
    target.setTextColor(fore)
    target.setBackgroundColor(back)
    target.write(string.char(code))
end

-- A block of colour with its corners rounded. options: `lip`, a colour for a
-- thin edge under it, taking the last row (what makes a two-row button look
-- like a button and puts its words in the middle); `slim`, a padding row
-- above and below a third of a cell thick, the way a text box is drawn.
function ui.box(target, x, y, width, height, color, options)
    target = surface(target)
    options = options or {}
    x, y = math.floor(x), math.floor(y)
    width, height = math.floor(width), math.floor(height)
    if width < 1 or height < 1 then return end
    if width < 3 or type(target.setTextColor) ~= "function" then
        return ui.fill(target, x, y, width, height, color)
    end
    local last = x + width - 1
    if options.slim and height >= 3 then
        block(target, x, y, { false, false, false, false, false, true }, color)
        block(target, last, y, { false, false, false, false, true, false }, color)
        block(target, x, y + height - 1, { false, true }, color)
        block(target, last, y + height - 1, { true }, color)
        for column = x + 1, last - 1 do
            block(target, column, y, { false, false, false, false, true, true }, color)
            block(target, column, y + height - 1, { true, true }, color)
        end
        ui.fill(target, x, y + 1, width, height - 2, color)
        return
    end
    local face = options.lip and height >= 2 and height - 1 or height
    if face < height then
        local row = y + height - 1
        block(target, x, row, { false, true }, options.lip)
        block(target, last, row, { true }, options.lip)
        for column = x + 1, last - 1 do block(target, column, row, { true, true }, options.lip) end
    end
    -- One row is too thin to round: it would be all corner.
    local lipped = face < height
    if face == 1 then
        ui.fill(target, x + 1, y, width - 2, 1, color)
        if lipped then
            block(target, x, y, { false, true, true, true, true, true }, color)
            block(target, last, y, { true, false, true, true, true, true }, color)
            if x >= 1 then remember(target, x, y, 1, color) end
            remember(target, last, y, 1, color)
        else
            ui.fill(target, x, y, 1, 1, color)
            ui.fill(target, last, y, 1, 1, color)
        end
        return
    end
    -- The corners first, while what is behind them is still known.
    block(target, x, y, { false, true, true, true, true, true }, color)
    block(target, last, y, { true, false, true, true, true, true }, color)
    if lipped then
        ui.fill(target, x, y + face - 1, 1, 1, color)
        ui.fill(target, last, y + face - 1, 1, 1, color)
    else
        block(target, x, y + face - 1, { true, true, true, true, false, true }, color)
        block(target, last, y + face - 1, { true, true, true, true, true, false }, color)
    end
    ui.fill(target, x + 1, y, width - 2, face, color)
    if face > 2 then ui.fill(target, x, y + 1, width, face - 2, color) end
    for _, column in ipairs({ x, last }) do
        for _, row in ipairs({ y, y + face - 1 }) do
            if column >= 1 and row >= 1 then remember(target, column, row, 1, color) end
        end
    end
end

-- The darker partner of a colour, for the edge under a button.
local LIPS = { [colors.orange] = colors.brown, [colors.lime] = colors.green,
    [colors.lightBlue] = colors.blue, [colors.cyan] = colors.blue, [colors.pink] = colors.magenta,
    [colors.magenta] = colors.purple, [colors.yellow] = colors.orange,
    [colors.white] = colors.lightGray, [colors.lightGray] = colors.gray }
function ui.lipOf(color) return LIPS[color] or colors.gray end

function ui.center(target, y, value, foreground, background, maxWidth)
    target = surface(target)
    local width = target.getSize()
    value = tostring(value or "")
    if maxWidth and #value > maxWidth then value = value:sub(1, maxWidth) end
    ui.text(target, math.max(1, math.floor((width - #value) / 2) + 1), y,
        value, foreground, background)
end

function ui.truncate(value, length)
    value = tostring(value or "")
    if #value <= length then return value end
    if length <= 2 then return value:sub(1, length) end
    return value:sub(1, length - 2) .. ".."
end

function ui.wrap(value, width)
    width = math.max(1, math.floor(tonumber(width) or 1))
    value = tostring(value or "")
    local lines = {}
    for paragraph in (value .. "\n"):gmatch("(.-)\n") do
        paragraph = util.trim(paragraph)
        if paragraph == "" then
            lines[#lines + 1] = ""
        else
            while #paragraph > width do
                local breakAt
                for index = width, 1, -1 do
                    if paragraph:sub(index, index) == " " then
                        breakAt = index
                        break
                    end
                end
                if not breakAt or breakAt < math.floor(width / 2) then
                    breakAt = width
                end
                lines[#lines + 1] = util.trim(paragraph:sub(1, breakAt))
                paragraph = util.trim(paragraph:sub(breakAt + 1))
            end
            if paragraph ~= "" then lines[#lines + 1] = paragraph end
        end
    end
    if #lines == 0 then lines[1] = "" end
    return lines
end

function ui.wrappedText(target, x, y, value, width, maxLines,
    foreground, background)
    width = math.max(1, math.floor(tonumber(width) or 1))
    maxLines = math.max(1, math.floor(tonumber(maxLines) or 1))
    local lines = ui.wrap(value, width)
    if #lines > maxLines then
        while #lines > maxLines do table.remove(lines) end
        lines[maxLines] = ui.truncate(lines[maxLines] .. "..", width)
    end
    for index, line in ipairs(lines) do
        ui.text(target, x, y + index - 1, line,
            foreground, background, width)
    end
    return #lines
end

-- The title each screen was last given, for the mark in front of it.
local headers = setmetatable({}, { __mode = "k" })
function ui.forgetHeader(target) headers[surface(target)] = nil end

function ui.header(target, title, subtitle, clockText)
    target = surface(target)
    local width = target.getSize()
    if phoneStyle then
        -- FoxyOS 19: the time, the title, and what it says about itself. A way
        -- back, when the page has one, goes in front of the title.
        ui.fill(target, 1, 1, width, 3, ui.theme.background)
        -- A steady clock: one whose colon blinks is the busiest thing on a page.
        local clock = tostring(clockText or util.formatClock()):gsub("^(%d+) (%d+)$", "%1:%2")
        -- In a window of the desktop, the taskbar has the clock.
        if not sidebars[target] then
            ui.text(target, math.max(1, width - #clock), 1, clock, ui.theme.muted,
                ui.theme.background)
        end
        ui.text(target, 2, 2, ui.truncate(title, width - 3),
            ui.theme.ink, ui.theme.background)
        if subtitle then
            ui.text(target, 2, 3, ui.truncate(subtitle, width - 3),
                ui.theme.muted, ui.theme.background)
        end
        headers[target] = { title = tostring(title or "") }
        return
    end
    ui.fill(target, 1, 1, width, subtitle and 3 or 2, ui.theme.panel)
    local titleWidth = clockText and (width - #clockText - 3) or (width - 3)
    ui.text(target, 2, 1, ui.truncate(title, math.max(1, titleWidth)),
        ui.theme.ink, ui.theme.panel)
    if clockText then
        ui.text(target, math.max(1, width - #clockText + 1), 1, clockText,
            ui.theme.accent, ui.theme.panel)
    end
    if subtitle then
        ui.text(target, 2, 2, ui.truncate(subtitle, width - 3),
            ui.theme.muted, ui.theme.panel)
    end
    ui.fill(target, 1, subtitle and 3 or 2, width, 1, ui.theme.accent)
end

local Scene = {}
Scene.__index = Scene

function ui.scene(target)
    target = surface(target)
    local width, height = target.getSize()
    return setmetatable({
        target = target,
        width = width,
        height = height,
        buttons = {},
    }, Scene)
end

-- Big writing, FoxyOS 19: digits and capitals three pixels wide and five
-- tall, for the one number or word a page is about -- a balance, the time.
-- `scale` 1 is two rows tall, 2 is four.
local BIG = {
    ["0"] = { 7, 5, 5, 5, 7 }, ["1"] = { 2, 6, 2, 2, 7 }, ["2"] = { 7, 1, 7, 4, 7 },
    ["3"] = { 7, 1, 7, 1, 7 }, ["4"] = { 5, 5, 7, 1, 1 }, ["5"] = { 7, 4, 7, 1, 7 },
    ["6"] = { 7, 4, 7, 5, 7 }, ["7"] = { 7, 1, 1, 2, 2 }, ["8"] = { 7, 5, 7, 5, 7 },
    ["9"] = { 7, 5, 7, 1, 7 }, A = { 7, 5, 7, 5, 5 }, B = { 6, 5, 6, 5, 6 },
    C = { 7, 4, 4, 4, 7 }, D = { 6, 5, 5, 5, 6 }, E = { 7, 4, 6, 4, 7 }, F = { 7, 4, 6, 4, 4 },
    G = { 7, 4, 5, 5, 7 }, H = { 5, 5, 7, 5, 5 }, I = { 7, 2, 2, 2, 7 }, J = { 1, 1, 1, 5, 7 },
    K = { 5, 5, 6, 5, 5 }, L = { 4, 4, 4, 4, 7 }, M = { 5, 7, 7, 5, 5 }, N = { 6, 5, 5, 5, 5 },
    O = { 7, 5, 5, 5, 7 }, P = { 7, 5, 7, 4, 4 }, Q = { 7, 5, 5, 7, 1 }, R = { 7, 5, 6, 5, 5 },
    S = { 7, 4, 7, 1, 7 }, T = { 7, 2, 2, 2, 2 }, U = { 5, 5, 5, 5, 7 }, V = { 5, 5, 5, 5, 2 },
    W = { 5, 5, 7, 7, 5 }, X = { 5, 5, 2, 5, 5 }, Y = { 5, 5, 7, 2, 2 }, Z = { 7, 1, 2, 4, 7 },
    ["$"] = { 3, 6, 7, 3, 6 }, ["-"] = { 0, 0, 7, 0, 0 }, ["+"] = { 0, 2, 7, 2, 0 },
    ["%"] = { 5, 1, 2, 4, 5 }, ["/"] = { 1, 1, 2, 4, 4 }, ["?"] = { 7, 1, 3, 0, 2 },
    -- One pixel wide.
    ["."] = { 0, 0, 0, 0, 1, narrow = true }, [","] = { 0, 0, 0, 1, 1, narrow = true },
    [":"] = { 0, 1, 0, 1, 0, narrow = true }, ["!"] = { 1, 1, 1, 0, 1, narrow = true },
    ["'"] = { 1, 1, 0, 0, 0, narrow = true }, [" "] = { 0, 0, 0, 0, 0, narrow = true },
}

function ui.bigWidth(text, scale)
    local cells = 0
    for index = 1, #text do
        local shape = BIG[text:sub(index, index):upper()] or BIG["?"]
        cells = cells + (shape.narrow and 1 or 2) * (scale or 1)
    end
    return cells
end

function ui.big(target, x, y, text, color, scale)
    target = surface(target)
    text, scale = tostring(text), scale or 1
    for index = 1, #text do
        local shape = BIG[text:sub(index, index):upper()] or BIG["?"]
        local bits = shape.narrow and 1 or 3
        local cells = (shape.narrow and 1 or 2) * scale
        local function lit(px, py)
            local column, row = math.floor(px / scale) + 1, math.floor(py / scale) + 1
            local line = shape[row]
            return line ~= nil and column <= bits
                and math.floor(line / 2 ^ (bits - column)) % 2 == 1
        end
        for cellY = 0, 2 * scale - 1 do
            for cellX = 0, cells - 1 do
                local pixels, any = {}, false
                for dy = 0, 2 do
                    for dx = 0, 1 do
                        local on = lit(cellX * 2 + dx, cellY * 3 + dy)
                        pixels[#pixels + 1], any = on, any or on
                    end
                end
                if any then block(target, x + cellX, y + cellY, pixels, color or ui.theme.ink) end
            end
        end
        x = x + cells
    end
end

-- A filled circle, or one seen from the side, drawn in sixths of a cell: `x`
-- and `y` are its middle, `wide` and `high` how far it reaches, all in cells.
-- `edge` is the colour of a thin rim.
function ui.disc(target, x, y, wide, high, color, edge)
    target = surface(target)
    wide, high = math.max(0.3, wide), math.max(0.3, high)
    local function inside(column, row, w, h)
        local pixels, count = {}, 0
        for dy = 0, 2 do
            for dx = 0, 1 do
                local px = (column + (dx + 0.5) / 2 - x) / w
                local py = (row + (dy + 0.5) / 3 - y) / h
                local on = px * px + py * py <= 1
                pixels[#pixels + 1], count = on, count + (on and 1 or 0)
            end
        end
        return pixels, count
    end
    for row = math.floor(y - high), math.ceil(y + high) do
        for column = math.floor(x - wide), math.ceil(x + wide) do
            local pixels, count = inside(column, row, wide, high)
            if count == 6 and edge and wide > 1.2 then
                -- Two colours are all a cell can have, so the face starts where
                -- the rim fills it.
                ui.fill(target, column, row, 1, 1, edge)
                pixels, count = inside(column, row, wide - 0.8, high - 0.55)
            elseif count > 0 and count < 6 then
                block(target, column, row, pixels, edge or color)
                count = 0
            end
            if count == 6 then ui.fill(target, column, row, 1, 1, color)
            elseif count > 0 then block(target, column, row, pixels, color) end
        end
    end
end

-- Money as people read it: $2,340 -- and the pence only when there are some.
-- The largest that fits in the middle of a row: scale 2, 1, or plain writing.
-- Returns the row under it.
function ui.centerBig(target, y, value, color, background, most)
    target = surface(target)
    local width = target.getSize()
    value = tostring(value or "")
    for scale = most or 2, 1, -1 do
        local wide = ui.bigWidth(value, scale)
        if wide <= width - 2 then
            ui.big(target, math.floor((width - wide) / 2) + 1, y, value, color, scale)
            return y + (scale > 2 and scale + 2 or scale + 1)
        end
    end
    ui.center(target, y, ui.truncate(value, width), color, background)
    return y + 1
end

function ui.amount(value, currency)
    value = tonumber(value) or 0
    local whole, sign = math.floor(math.abs(value)), value < 0 and "-" or ""
    local cents = math.floor((math.abs(value) - whole) * 100 + 0.5)
    if cents >= 100 then whole, cents = whole + 1, 0 end
    local digits = string.format("%d", whole):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return sign .. (currency or "$") .. digits:gsub("^,", "")
        .. (cents > 0 and string.format(".%02d", cents) or "")
end

-- A person, a company, a shop: a tile of their own colour with their initial.
-- Three cells by two; the same name is always the same colour.
local AVATAR = { colors.orange, colors.lightBlue, colors.lime, colors.pink, colors.yellow,
    colors.cyan, colors.purple, colors.magenta, colors.red }
function ui.avatarColor(name)
    local hash = 7
    for index = 1, #tostring(name) do
        hash = (hash * 31 + tostring(name):byte(index)) % 65521
    end
    return AVATAR[hash % #AVATAR + 1]
end
function ui.avatar(target, x, y, name, color)
    color = color or ui.avatarColor(name)
    target = surface(target)
    ui.fill(target, x, y, 3, 1, color)
    for column = x, x + 2 do block(target, column, y + 1, { true, true }, ui.lipOf(color)) end
    ui.text(target, x + 1, y, tostring(name or "?"):match("%w") and
        tostring(name):match("%w"):upper() or "?", ui.inkOn(color), color)
end

-- The same, large, for a page about them: eight cells by four.
function ui.portrait(target, x, y, name, color)
    color = color or ui.avatarColor(name)
    ui.box(target, x, y, 8, 4, color)
    local letter = tostring(name or "?"):match("%w") and tostring(name):match("%w"):upper() or "?"
    ui.big(target, x + 3, y + 1, letter, ui.inkOn(color))
end

-- One entry of a list, two rows: what it is, and under it what about it.
-- spec: title, detail, right (small, on the first row), badge (a count),
-- strong (unread: both lines lit), and in front of it `avatar` (a name),
-- `icon` (an app's), or `mark` (a colour down the side).
function Scene:row(id, x, y, width, spec)
    local target = self.target
    local left = x
    if spec.icon and ui.icon then
        ui.icon(target, x, y, spec.icon)
        left = x + ui.ICON_WIDTH + 1
    elseif spec.avatar then
        ui.avatar(target, x, y, spec.avatar, spec.color)
        left = x + 4
    elseif spec.mark then
        for row = y, spec.slim and y or y + 1 do
            ui.text(target, x, row, "\149", spec.mark, ui.theme.background)
        end
        left = x + 2
    end
    local last = x + width - 1
    local right = spec.right and tostring(spec.right) or ""
    -- on = true or false: a switch at the right of it.
    if spec.on ~= nil then
        ui.fill(target, last - 3, y, 4, 1, spec.on and ui.theme.success or ui.theme.panel)
        ui.fill(target, spec.on and last - 1 or last - 3, y, 2, 1, id and ui.theme.ink
            or ui.theme.muted)
        last, right = last - 5, ""
    end
    ui.text(target, left, y, ui.truncate(tostring(spec.title or ""), last - left + 1
        - (#right > 0 and #right + 1 or 0)), spec.ink or ui.theme.ink)
    if #right > 0 then
        ui.text(target, last - #right + 1, y, right, spec.rightInk or ui.theme.muted)
    end
    -- slim: one row, for a list of settings.
    if spec.slim then
        if id then self:hotspot(id, x, y, width, 1) end
        return
    end
    if spec.on ~= nil then last = last + 5 end
    local badge = spec.badge and spec.badge ~= 0 and (type(spec.badge) == "number"
        and (spec.badge > 9 and "9+" or tostring(spec.badge)) or tostring(spec.badge)) or ""
    ui.text(target, left, y + 1, ui.truncate((tostring(spec.detail or ""):gsub("%s+", " ")),
        last - left + 1 - (#badge > 0 and #badge + 3 or 0)),
        spec.strong and ui.theme.ink or ui.theme.muted)
    if #badge > 0 then
        ui.text(target, last - #badge - 1, y + 1, " " .. badge .. " ",
            ui.theme.accentInk or colors.black, ui.theme.accent)
    end
    if id then self:hotspot(id, x, y, width, 2) end
end

-- What a page says when it has nothing to show: in the middle of what is
-- left of it, not a line lost in the corner.
function ui.empty(target, top, bottom, title, body)
    local width = surface(target).getSize()
    local lines = body and ui.wrap(body, math.min(width - 6, 34)) or {}
    local y = math.max(top, math.floor((top + bottom - #lines - 1) / 2))
    ui.center(target, y, ui.truncate(title, width - 2), ui.theme.ink)
    for index, line in ipairs(lines) do
        if y + index <= bottom then ui.center(target, y + index, line, ui.theme.muted) end
    end
end

-- Something that takes over the screen and wants an answer: a call, a
-- payment, a gate. FoxyOS 19: one look for all of them. The top is spec.color
-- with spec.big (an amount) or spec.name (a person) on it, and rings going
-- out from it while spec.frame counts; under it spec.kicker, spec.title and
-- spec.body; at the bottom spec.yes and spec.no, each { id, label, color },
-- and with spec.back a mark at the top left that leaves without either.
-- Returns the scene to wait on.
function ui.callout(target, spec)
    target = surface(target)
    local width, height = target.getSize()
    local color = spec.color or ui.theme.accent
    local ink = ui.inkOn(color)
    ui.clear(target)
    local band = math.max(5, math.floor(height * 0.4))
    ui.fill(target, 1, 1, width, band, color)
    local middle = math.floor((band + 1) / 2)
    local half = 0
    if spec.big and ui.bigWidth(spec.big, 2) <= width - 4 and band >= 7 then
        half = math.ceil(ui.bigWidth(spec.big, 2) / 2)
        ui.big(target, math.floor((width - ui.bigWidth(spec.big, 2)) / 2) + 1, middle - 1,
            spec.big, ink, 2)
    elseif spec.big then
        half = math.ceil(ui.bigWidth(spec.big) / 2)
        ui.big(target, math.floor((width - ui.bigWidth(spec.big)) / 2) + 1, middle, spec.big, ink)
    elseif spec.name then
        half = 4
        ui.portrait(target, math.floor((width - 8) / 2) + 1, math.max(1, middle - 1), spec.name,
            color == ui.avatarColor(spec.name) and colors.white or nil)
    end
    if spec.frame then
        local faint = ui.lipOf(color)
        local out = half + 1 + spec.frame % 3
        for ring = out, out + 3, 3 do
            local left = math.floor((width + 1) / 2) - ring
            if left >= 1 then
                ui.text(target, left, middle, "(", ring == out and ink or faint)
                ui.text(target, width + 1 - left, middle, ")", ring == out and ink or faint)
            end
        end
    end
    local y = band + 2
    if spec.kicker then
        ui.center(target, y, ui.truncate(spec.kicker, width - 2), ui.theme.muted)
        y = y + 1
    end
    for index, line in ipairs(ui.wrap(tostring(spec.title or ""), width - 4)) do
        if index > 2 then break end
        ui.center(target, y, line, ui.theme.ink)
        y = y + 1
    end
    local buttons = (spec.yes and 3 or 0) + (spec.no and 2 or 0)
    -- A blank row before the words and after them, as long as there is room.
    local words = ui.wrap(tostring(spec.body or ""), math.min(width - 4, 44))
    local last = height - buttons - 1
    if y + #words <= last then y = y + 1 end
    for index, line in ipairs(words) do
        if y + index - 1 > last then break end
        ui.center(target, y + index - 1, line, ui.theme.muted)
    end
    local scene = ui.scene(target)
    if spec.back then
        ui.text(target, 2, 1, "\17", ink, color)
        scene:hotspot("back", 1, 1, 6, 2)
    end
    local wide = math.min(width - 2, 40)
    local x = math.floor((width - wide) / 2) + 1
    if spec.yes then
        scene:button(spec.yes[1], x, height - (spec.no and 4 or 2), wide, 2, spec.yes[2],
            { background = spec.yes[3] or ui.theme.success, foreground = ui.inkOn(spec.yes[3]
                or ui.theme.success) })
    end
    if spec.no then
        scene:button(spec.no[1], x, height - 1, wide, 2, spec.no[2],
            { background = spec.no[3] or ui.theme.panel, foreground = spec.no[3]
                and ui.inkOn(spec.no[3]) or ui.theme.ink })
    end
    return scene
end

-- The one thing a page is for making more of -- a chat, a friend -- at the
-- right of its title.
function Scene:action(id, label, options)
    options = options or {}
    local wide = #label + 2
    -- A long title makes room for it.
    local head = phoneStyle and headers[self.target]
    if head and #head.title > self.width - wide - 3 then
        ui.fill(self.target, 2, 2, self.width - 1, 1, ui.theme.background)
        ui.text(self.target, 2, 2, ui.truncate(head.title, self.width - wide - 3), ui.theme.ink)
    end
    self:button(id, self.width - wide, 2, wide, 2, label, { background = options.background
        or ui.theme.accent, foreground = options.foreground or ui.theme.accentInk
        or ui.inkOn(ui.theme.accent) })
end

-- How long ago, short: now, 5m, 3h, 2d.
function ui.ago(ms)
    if not tonumber(ms) or ms <= 0 then return "" end
    local minutes = math.floor((util.nowMs() - ms) / 60000)
    if minutes < 1 then return "now" end
    if minutes < 60 then return minutes .. "m" end
    if minutes < 1440 then return math.floor(minutes / 60) .. "h" end
    return math.floor(minutes / 1440) .. "d"
end

-- What a button looks like: rounded, its words in the middle. Words that
-- cannot sit in the middle of its rows -- one line in two rows -- get the
-- last row as a thin edge instead of an empty half.
local function drawButton(target, x, y, width, height, label, background, foreground, slim)
    if slim then
        ui.box(target, x, y, width, height, background, { slim = true })
        ui.text(target, x + math.floor((width - #label) / 2), y + math.floor(height / 2), label,
            foreground, background)
        return
    end
    -- The colour of the page itself: words, not a button with an edge.
    local bare = background == ui.behind(target, x, y)
    local labelWidth = math.max(1, width - 2)
    local lines = ui.wrap(label or "", labelWidth)
    if #lines > height then
        while #lines > height do table.remove(lines) end
        lines[height] = ui.truncate(lines[height] .. "..", labelWidth)
    end
    local lipped = height >= 2 and lines[1] ~= "" and (height - #lines) % 2 == 1
    if not bare then
        ui.box(target, x, y, width, height, background, { lip = lipped
            and ui.lipOf(background) or nil })
    end
    local face = lipped and height - 1 or height
    local firstY = y + math.floor((face - #lines) / 2)
    for index, line in ipairs(lines) do
        local textX = x + math.max(0, math.floor((width - #line) / 2))
        if line ~= "" then ui.text(target, textX, firstY + index - 1, line, foreground, background) end
    end
end

-- FoxyOS 19: on a phone the way back is always the same thing in the same
-- place: a mark before the title, and the title itself. A page's "< Back" or
-- "< Home" button, wherever it asked to be, becomes that.
local function backMark(scene, id)
    local header = headers[scene.target]
    if not header then return false end
    local width = scene.width
    ui.fill(scene.target, 1, 2, math.min(width, #header.title + 3), 1, ui.theme.background)
    ui.text(scene.target, 1, 2, "\17", ui.theme.accent)
    ui.text(scene.target, 3, 2, ui.truncate(header.title, width - 3), ui.theme.ink)
    scene:hotspot(id, 1, 1, math.min(width, math.max(9, #header.title + 3)), 2)
    scene.backId = id
    return true
end

function Scene:button(id, x, y, width, height, label, options)
    options = options or {}
    width, height = math.max(1, width), math.max(1, height)
    if phoneStyle and (id == "back" or id == "home") and y == self.height and height == 1
        and tostring(label):match("^<") and not options.keep and backMark(self, id) then
        return
    end
    local background = options.background or ui.theme.panel
    local foreground = options.foreground or ui.theme.ink
    -- The dark partner of the main colour was for white writing; brown
    -- buttons are what that looked like. The main colour itself reads.
    if background == ui.theme.accentDark and not options.foreground then
        background, foreground = ui.theme.accent, ui.theme.accentInk or ui.inkOn(ui.theme.accent)
    end
    if options.disabled then
        background, foreground = colors.gray, colors.lightGray
    end
    local target = self.target
    drawButton(target, x, y, width, height, label, background, foreground, options.slim)

    if not options.disabled then
        self.buttons[#self.buttons + 1] = {
            id = id, x1 = x, y1 = y,
            x2 = x + width - 1, y2 = y + height - 1,
            background = background, flash = options.flash,
            -- Pressed, for a moment: the same button, lit.
            press = function()
                drawButton(target, x, y, width, height, label, ui.theme.ink, colors.black,
                    options.slim)
            end,
        }
    end
end

-- A tap target with nothing painted in it. An icon caption can share the
-- icon's hit area without a panel drawn behind the words.
function Scene:hotspot(id, x, y, width, height)
    self.buttons[#self.buttons + 1] = {
        id = id, x1 = x, y1 = y,
        x2 = x + math.max(1, width) - 1,
        y2 = y + math.max(1, height) - 1,
        flash = false,
    }
end

function Scene:hit(x, y)
    for index = #self.buttons, 1, -1 do
        local button = self.buttons[index]
        if x >= button.x1 and x <= button.x2
            and y >= button.y1 and y <= button.y2 then
            return button.id, button
        end
    end
    return nil
end

-- FoxyOS 19: what Scene:wait needs of the text fields, which are further
-- down, and whether the last tap was on a monitor (nobody can type on one).
local typing = { touched = false, at = 0 }

-- How long until it is safe to go off and ask something: 0 when nobody has
-- typed into a field for a moment.
function ui.typingPause()
    return math.max(0, 1500 - (util.nowMs() - typing.at))
end

-- A message that does not stop anything: along the top of whatever is on the
-- screen, for a few seconds, while the page under it goes on working. A tap
-- goes to the page, and the message goes away.
local toast
local function drawToast(target)
    local width = target.getSize()
    local lines = toast.lines
    ui.box(target, 1, 1, width, #lines + 1, toast.color, { lip = ui.lipOf(toast.color) })
    local ink = ui.inkOn(toast.color)
    for index, line in ipairs(lines) do
        ui.fill(target, 1, index, width, 1, toast.color)
        ui.text(target, 2, index, line, ink)
    end
end
function ui.toastShown() return toast end
function ui.clearToast() toast = nil end

-- Buttons that turn a page or scroll a list. The wheel presses them, so every
-- list that has them can be scrolled, without each saying so.
local WHEEL = {
    [1] = { "down", "scrolldown", "pagedown", "page:next", "next", "newer" },
    [-1] = { "up", "scrollup", "pageup", "page:prev", "prev", "older" },
}

function Scene:has(id)
    for _, button in ipairs(self.buttons) do if button.id == id then return true end end
    return false
end

-- A list that scrolls: spec = { items, top, bottom, pitch (rows each),
-- state (kept between draws: its offset), draw(item, index, y, width) }. The
-- wheel, the arrow keys and Page Up / Down move it, and a bar down the right
-- edge says where in it you are -- with arrows on a screen that is touched.
function Scene:list(spec)
    local target, width = self.target, self.width
    local pitch, items, state = spec.pitch or 3, spec.items, spec.state
    local rows = spec.bottom - spec.top + 1
    local fits = math.max(1, math.floor((rows + (spec.gap or 0)) / pitch))
    local most = math.max(0, #items - fits)
    state.offset = math.max(0, math.min(math.floor(state.offset or 0), most))
    local over = most > 0
    local room = over and width - 1 or width
    for slot = 1, math.min(fits, #items - state.offset) do
        spec.draw(items[state.offset + slot], state.offset + slot, spec.top + (slot - 1) * pitch, room)
    end
    if over then
        local tall = math.max(1, math.floor(rows * fits / #items + 0.5))
        local at = spec.top + math.floor((rows - tall) * state.offset / most + 0.5)
        for y = spec.top, spec.bottom do
            local on = y >= at and y < at + tall
            ui.text(target, width, y, "\149", on and ui.theme.accent or ui.theme.panel,
                ui.theme.background)
        end
        self:hotspot("__up", width, spec.top, 1, math.floor(rows / 2))
        self:hotspot("__down", width, spec.top + math.floor(rows / 2), 1, rows - math.floor(rows / 2))
        self.scroller = { state = state, most = most, page = math.max(1, fits - 1),
            step = pitch >= 2 and 1 or 3 }
    end
    return fits
end

function Scene:scrollBy(step)
    local scroller = self.scroller
    if not scroller then return false end
    local offset = math.max(0, math.min(scroller.most, scroller.state.offset + step))
    local moved = offset ~= scroller.state.offset
    if moved and scroller.field then scroller.field.focused = false end
    scroller.state.offset = offset
    return moved
end

-- FoxyOS 13: monitors that face a till's customers. A tap on one is the
-- customer's, so it never presses a button on the till's own screen.
local customerScreens = {}
function ui.customerScreen(name)
    if name then customerScreens[name] = true end
end

function Scene:wait(options)
    options = options or {}
    local timer
    if options.tickRate then
        timer = os.startTimer(options.tickRate)
    end
    local idleTimer

    local function cancelTimer(timerId)
        if timerId and os.cancelTimer then pcall(os.cancelTimer, timerId) end
    end

    local backgroundTimer

    local function backgroundDue()
        if not backgroundIntervalMs or not backgroundHandler
            or backgroundRunning or not inFront(self.target) then return nil end
        local remaining = math.max(0, backgroundIntervalMs - (util.nowMs() - lastBackgroundMs))
        -- FoxyOS 19: asking the Bank something swallows whatever is typed while
        -- the answer is on its way, so it waits for a pause in the typing.
        return math.max(remaining, ui.typingPause())
    end

    local function scheduleBackgroundTimer()
        local remaining = backgroundDue()
        if not remaining then return nil end
        return os.startTimer(math.max(0.05, remaining / 1000))
    end

    local function runBackgroundTask()
        local remaining = backgroundDue()
        if not remaining or remaining > 0 then return false end
        lastBackgroundMs = util.nowMs()
        backgroundRunning = true
        local ok, tookOver = pcall(backgroundHandler)
        backgroundRunning = false
        lastBackgroundMs = util.nowMs()
        if not ok then error(tookOver, 0) end
        return tookOver == true
    end

    local function scheduleIdleTimer()
        if not idleTimeoutMs or not idleHandler or idleHandling
            or not inFront(self.target) then return nil end
        local remaining = math.max(50, idleTimeoutMs - ui.idleForMs())
        return os.startTimer(remaining / 1000)
    end

    local function finish(action)
        cancelTimer(timer)
        cancelTimer(idleTimer)
        cancelTimer(backgroundTimer)
        return action
    end

    local function recordActivity()
        if idleHandling then return end
        ui.noteActivity()
        cancelTimer(idleTimer)
        idleTimer = scheduleIdleTimer()
    end

    local function handleIdle()
        if idleHandling or not idleTimeoutMs or not idleHandler
            or ui.idleForMs() < idleTimeoutMs or not inFront(self.target) then return false end
        idleHandling = true
        local ok, err = pcall(idleHandler, ui.idleForMs())
        idleHandling = false
        ui.noteActivity()
        if not ok then error(err, 0) end
        return true
    end

    -- FoxyOS 16: a banner held on top of this screen, drawn last.
    local function onTop()
        return overlay and overlay.target == self.target and overlay or nil
    end
    local function drawOverlay()
        local shown = onTop()
        if shown and shown.draw then pcall(shown.draw, self.target) end
    end

    -- Run it before waiting too, so a screen that ticks faster than the
    -- interval still lets the task through.
    if runBackgroundTask() then return finish("__wake") end
    drawOverlay()
    idleTimer = scheduleIdleTimer()
    backgroundTimer = scheduleBackgroundTimer()
    local toastTimer
    if toast and toast.target == self.target then
        if util.nowMs() >= toast.until_ms then
            toast = nil
        elseif not onTop() then
            drawToast(self.target)
            toastTimer = os.startTimer(math.max(0.05, (toast.until_ms - util.nowMs()) / 1000))
        end
    end
    while true do
        local event = { os.pullEvent() }
        local shown = (event[1] == "mouse_click" or event[1] == "monitor_touch")
            and not customerScreens[event[2]] and onTop()
        local onBanner = shown and event[4] >= (shown.top or 1)
            and event[4] <= (shown.bottom or 0)
        if event[1] == "monitor_touch" and customerScreens[event[2]] then
            -- FoxyOS 13: a customer's screen. Their tap is theirs.
        elseif onBanner then
            -- FoxyOS 16: the banner's own buttons; the rest of it is not the
            -- screen's to answer.
            recordActivity()
            for _, button in ipairs(shown.buttons or {}) do
                if event[3] >= button.x1 and event[3] <= button.x2
                    and event[4] >= button.y1 and event[4] <= button.y2 then
                    local ok, err = pcall(shown.tap, button.id)
                    if not ok then error(err, 0) end
                    return finish("__wake")
                end
            end
        elseif event[1] == "mouse_click" or event[1] == "monitor_touch" then
            if handleIdle() then return finish("__idle") end
            recordActivity()
            typing.touched = event[1] == "monitor_touch"
            local action, button = self:hit(event[3], event[4])
            -- A tap takes the message away and still does what it was for.
            local dismissed = toastTimer and toast and event[4] <= #toast.lines + 1
            if toastTimer then toast = nil end
            if action == "__up" or action == "__down" then
                self:scrollBy((action == "__down" and 1 or -1) * self.scroller.page)
                return finish("__scroll")
            end
            if not action and dismissed then return finish("__wake") end
            for _, entry in ipairs(action and self.fields or {}) do
                if action == "field:" .. entry.id or action == "field" then
                    for _, other in ipairs(self.fields) do other.field.focused = other == entry end
                    typing.place(entry, event[3], event[4])
                    -- On a monitor there is nothing to type on but the screen
                    -- itself, so the box opens the keyboard drawn on it.
                    if typing.touched and not self.ownKeyboard then
                        finish()
                        local field = entry.field
                        local typed = ui.input(self.target, field.title or field.placeholder
                            or "Write", { initial = field.value, maxLength = field.maxLength,
                                minLength = 0, allowSpace = true, mode = field.mode,
                                mask = field.mask })
                        field.focused = false
                        if typed then
                            field.value, field.cursor = typed, #typed
                            typing.at = 0
                            return "submit:" .. entry.id
                        end
                        return "__edit"
                    end
                end
            end
            if action then
                if options.flash ~= false and button.flash ~= false and button.press then
                    button.press()
                    sleep(0.05)
                end
                return finish(action)
            end
        elseif event[1] == "key" then
            if handleIdle() then return finish("__idle") end
            recordActivity()
            local code = event[2]
            local focus = self:focus()
            local action = options.keys and options.keys[code]
            if focus then
                if code == keys.enter or (keys.numPadEnter and code == keys.numPadEnter) then
                    if focus.field.breaks and not action then
                        ui.fieldInsert(focus.field, "\n")
                        return finish("__edit")
                    end
                    return finish(action or ("submit:" .. focus.id))
                end
                if typing.key(focus.field, code) then return finish("__edit") end
            end
            if action then return finish(action) end
            if code == keys.up or code == keys.down then
                if self:scrollBy(code == keys.down and self.scroller and self.scroller.step
                    or -(self.scroller and self.scroller.step or 0)) then return finish("__scroll") end
            elseif code and (code == keys.pageUp or code == keys.pageDown) then
                if self.scroller and self:scrollBy(self.scroller.page
                    * (code == keys.pageDown and 1 or -1)) then return finish("__scroll") end
            elseif code and (code == keys.backspace or code == keys.escape) and not options.onChar then
                -- FoxyOS 19: Backspace goes back, wherever there is a way back.
                local way = self.backId or self:has("back") and "back"
                    or code == keys.escape and self:has("cancel") and "cancel"
                if way then return finish(way) end
            end
        elseif event[1] == "char" or event[1] == "paste" then
            if handleIdle() then return finish("__idle") end
            recordActivity()
            local action = event[1] == "char" and options.onChar and options.onChar(event[2])
            if action then return finish(action) end
            local focus = self:focus()
            -- A page whose field is waiting to be typed in: just type.
            for _, entry in ipairs(not focus and self.fields or {}) do
                if entry.field.auto and not focus then
                    entry.field.focused, focus = true, entry
                end
            end
            if focus then
                ui.fieldInsert(focus.field, event[2])
                return finish("__edit")
            end
        elseif backgroundTimer and event[1] == "timer"
            and event[2] == backgroundTimer then
            if runBackgroundTask() then return finish("__wake") end
            drawOverlay()
            backgroundTimer = scheduleBackgroundTimer()
        elseif idleTimer and event[1] == "timer" and event[2] == idleTimer then
            if handleIdle() then return finish("__idle") end
            idleTimer = scheduleIdleTimer()
        elseif timer and event[1] == "timer" and event[2] == timer then
            if handleIdle() then return finish("__idle") end
            return finish("__tick")
        elseif event[1] == "mouse_scroll" then
            -- FoxyOS 18.3: the scroll wheel, for a screen that scrolls. FoxyOS
            -- 19: any screen with a list, or with buttons that turn pages.
            if handleIdle() then return finish("__idle") end
            recordActivity()
            local way = event[2] > 0 and 1 or -1
            if self.scroller then
                if self:scrollBy(way * self.scroller.step) then return finish("__scroll") end
            elseif options.scroll then
                return finish(way > 0 and "__scrolldown" or "__scrollup")
            else
                for _, id in ipairs(WHEEL[way]) do
                    if self:has(id) then return finish(id) end
                end
            end
        elseif toastTimer and event[1] == "timer" and event[2] == toastTimer then
            toast = nil
            return finish("__wake")
        elseif event[1] == "mouse_drag" and options.drag then
            -- FoxyOS 17: dragging across a screen that paints, like Icon
            -- Creator's canvas, lands on whatever it passes over.
            recordActivity()
            local action = self:hit(event[3], event[4])
            if action then return finish(action) end
        elseif event[1] == "file_transfer" and options.files then
            -- FoxyOS 17: files dragged onto this computer's screen, for a
            -- screen that asked for them. Read them from scene.dropped.
            recordActivity()
            self.dropped = event[2]
            return finish("__files")
        elseif event[1] == "term_resize" then
            -- FoxyOS 18: a window made bigger or smaller. Drawn again to fit.
            return finish("__wake")
        elseif event[1] == "terminate" then
            return finish("__terminate")
        end
    end
end

-- App icons, FoxyOS 17 ------------------------------------------------------------
-- An icon is 8x6 pixels (see util.validIcon). One screen cell holds 2x3 of
-- them with ComputerCraft's block characters, which have two colours a cell:
-- so an icon is 4x2 cells, and a 2x3 block painted in three colours shows
-- the two it has most of. Icon Creator's preview is drawn the same way, so
-- what it shows is what the Home Screen shows.
ui.ICON_WIDTH, ui.ICON_HEIGHT = 4, 2
local ICON_HEX = "0123456789abcdef"
local ICON_BITS = { 1, 2, 4, 8, 16 }

function ui.hexColor(digit)
    local at = ICON_HEX:find(tostring(digit or ""), 1, true)
    return at and 2 ^ (at - 1) or colors.black
end

function ui.iconRows(icon)
    local rows = {}
    for row in (tostring(icon or "") .. "/"):gmatch("([^/]*)/") do rows[#rows + 1] = row end
    return rows
end

-- One cell from its six pixels, top left to bottom right: its character and
-- two colours. The bottom-right pixel is always the cell's background.
function ui.iconCell(pixels)
    local counts, order = {}, {}
    for _, pixel in ipairs(pixels) do
        if not counts[pixel] then
            counts[pixel] = 0
            order[#order + 1] = pixel
        end
        counts[pixel] = counts[pixel] + 1
    end
    table.sort(order, function(a, b) return counts[a] > counts[b] end)
    local first, second = order[1], order[2] or order[1]
    local mapped = {}
    for index, pixel in ipairs(pixels) do
        mapped[index] = (pixel == first or pixel == second) and pixel or first
    end
    local back = mapped[6]
    local fore = back == first and second or first
    local code = 0
    for index = 1, 5 do
        if mapped[index] == fore and fore ~= back then code = code + ICON_BITS[index] end
    end
    return string.char(128 + code), fore, back
end

-- `cellsWide`, `cellsHigh`, FoxyOS 18.3: a cover is drawn the same way, 6x4.
function ui.icon(target, x, y, icon, cellsWide, cellsHigh)
    target = surface(target)
    local rows = ui.iconRows(icon)
    for cellY = 0, (cellsHigh or ui.ICON_HEIGHT) - 1 do
        for cellX = 0, (cellsWide or ui.ICON_WIDTH) - 1 do
            local pixels = {}
            for dy = 1, 3 do
                local row = rows[cellY * 3 + dy] or ""
                for dx = 1, 2 do
                    local at = cellX * 2 + dx
                    pixels[#pixels + 1] = row:sub(at, at) ~= "" and row:sub(at, at) or "f"
                end
            end
            local char, fore, back = ui.iconCell(pixels)
            target.setCursorPos(x + cellX, y + cellY)
            target.setTextColor(ui.hexColor(fore))
            target.setBackgroundColor(ui.hexColor(back))
            target.write(char)
            remember(target, x + cellX, y + cellY, 1, ui.hexColor(back))
        end
    end
end

-- FoxyOS 17: an icon in its frame -- half a cell of the frame colour down
-- each side, just outside the picture, on whatever `back` is (the
-- wallpaper). A 4-cell icon reads as a framed tile five cells wide, where it
-- used to be a block of colour six wide. Every icon has its own coloured
-- background inside, so the frame is what sets each one apart.
ui.ICON_FRAME = colors.lightGray

function ui.iconFramed(target, x, y, icon, frame, back)
    target = surface(target)
    frame, back = frame or ui.ICON_FRAME, back or ui.theme.background
    -- 149 has its left column lit: the text colour on the left, the
    -- background on the right.
    for row = 0, ui.ICON_HEIGHT - 1 do
        target.setCursorPos(x - 1, y + row)
        target.setTextColor(back)
        target.setBackgroundColor(frame)
        target.write(string.char(149))
        target.setCursorPos(x + ui.ICON_WIDTH, y + row)
        target.setTextColor(frame)
        target.setBackgroundColor(back)
        target.write(string.char(149))
    end
    ui.icon(target, x, y, icon)
end

-- Covers, FoxyOS 18.3: songs, radios and playlists. FoxyOS 18.4: square --
-- 12x12 pixels, 6x4 cells, each cell's six pixels as near square as the
-- screen draws them. Nothing drawn yet is a grey square with a note in it.
ui.COVER_WIDTH, ui.COVER_HEIGHT = 6, 4
ui.COVER_NONE = (function()
    local rows = {}
    for y = 1, 12 do
        local row = {}
        for x = 1, 12 do
            local note = (x >= 6 and x <= 7 and y >= 3 and y <= 9) or (x >= 8 and x <= 9 and y == 3)
                or (x >= 4 and x <= 7 and y >= 8 and y <= 10)
            row[x] = note and "8" or "7"
        end
        rows[y] = table.concat(row)
    end
    return table.concat(rows, "/")
end)()

-- `scale` 2 is twice as wide and as tall, and so on: 6x4 cells times that.
function ui.cover(target, x, y, cover, scale)
    cover = util.validCover(cover) and cover or ui.COVER_NONE
    if (scale or 1) <= 1 then
        return ui.icon(target, x, y, cover, ui.COVER_WIDTH, ui.COVER_HEIGHT)
    end
    target = surface(target)
    local rows = ui.iconRows(cover)
    local sw, sh = target.getSize()
    for cellY = 0, ui.COVER_HEIGHT * scale - 1 do
        for cellX = 0, ui.COVER_WIDTH * scale - 1 do
            local seen = {}
            for dy = 0, 2 do
                for dx = 0, 1 do
                    local px = math.floor((cellX * 2 + dx) / scale) + 1
                    local py = math.floor((cellY * 3 + dy) / scale) + 1
                    seen[#seen + 1] = ui.hexColor((rows[py] or ""):sub(px, px))
                        or colors.black
                end
            end
            -- Two colours at most: a pixel this big never shares a cell with
            -- more than one other.
            local back, fore, code = seen[6], nil, 128
            for index = 1, 5 do
                if seen[index] ~= back then
                    fore, code = seen[index], code + BLOCK_BITS[index]
                end
            end
            local column, row = x + cellX, y + cellY
            if column >= 1 and row >= 1 and column <= sw and row <= sh then
                target.setCursorPos(column, row)
                target.setTextColor(fore or back)
                target.setBackgroundColor(back)
                target.write(string.char(code))
            end
        end
    end
end

-- The colour around an icon on a wider tile: the one down its sides.
function ui.iconEdge(icon)
    local rows, counts, best = ui.iconRows(icon), {}, nil
    for _, row in ipairs(rows) do
        for _, at in ipairs({ 1, 8 }) do
            local pixel = row:sub(at, at)
            if pixel ~= "" then counts[pixel] = (counts[pixel] or 0) + 1 end
        end
    end
    best = (rows[1] or ""):sub(1, 1)
    for pixel, count in pairs(counts) do
        if count > (counts[best] or 0) then best = pixel end
    end
    return ui.hexColor(best)
end

-- Icon Creator, FoxyOS 17: painting an app's icon, a pixel at a time. Tap a
-- colour, then the pixels -- or drag across them; Fill paints every one.
-- Beside the canvas is the icon at its real size, as the Home Screen draws
-- it. Returns the icon, or nil when it was cancelled.
-- FoxyOS 18.3: `kind` "cover" paints a cover instead. FoxyOS 18.4: 12x12, each
-- pixel two cells wide so the canvas is square too.
function ui.iconCreator(target, icon, title, kind)
    target = surface(target)
    local cover = kind == "cover"
    local wide, high = cover and 12 or 8, cover and 12 or 6
    local valid = cover and util.validCover or util.validIcon
    local start = valid(icon) and ui.iconRows(icon) or nil
    local pixels = {}
    for y = 1, high do
        pixels[y] = {}
        for x = 1, wide do pixels[y][x] = start and start[y]:sub(x, x) or (cover and "f" or "b") end
    end
    local pen = "0"
    local function painted()
        local rows = {}
        for y = 1, high do rows[y] = table.concat(pixels[y]) end
        return table.concat(rows, "/")
    end
    -- FoxyOS 18.4.1: a screen draws two colours in each block of 2x3 pixels,
    -- no more, so a third in a block came out as something else once it was
    -- saved. The canvas keeps to it as you paint: the colour just painted
    -- stays, and the block's other pixels take the most common colour of the
    -- rest. What you see is what gets saved.
    local function keepTwo(blockX, blockY, keep)
        local spots, counts, order = {}, {}, {}
        for dy = 1, 3 do
            for dx = 1, 2 do
                local x, y = blockX * 2 + dx, blockY * 3 + dy
                if pixels[y] and pixels[y][x] then
                    local pixel = pixels[y][x]
                    spots[#spots + 1] = { x = x, y = y }
                    if not counts[pixel] then
                        counts[pixel] = 0
                        order[#order + 1] = pixel
                    end
                    counts[pixel] = counts[pixel] + 1
                end
            end
        end
        if #order <= 2 then return end
        if not keep then
            table.sort(order, function(a, b) return counts[a] > counts[b] end)
            keep = order[1]
        end
        local other
        for _, pixel in ipairs(order) do
            if pixel ~= keep and (not other or counts[pixel] > counts[other]) then other = pixel end
        end
        for _, spot in ipairs(spots) do
            local pixel = pixels[spot.y][spot.x]
            if pixel ~= keep and pixel ~= other then pixels[spot.y][spot.x] = other end
        end
    end
    for blockY = 0, math.ceil(high / 3) - 1 do
        for blockX = 0, math.ceil(wide / 2) - 1 do keepTwo(blockX, blockY) end
    end
    while true do
        local width, height = target.getSize()
        local pixelWidth = cover and (width >= 64 and 4 or 2) or (width >= 40 and 3 or 2)
        local pixelHeight = cover and (height >= 31 and 2 or 1) or (height >= 19 and 2 or 1)
        local left, top = 2, 4
        ui.clear(target)
        ui.header(target, cover and "Cover" or "Icon Creator", ui.truncate(title
            or "Your app", width - 3), util.formatClock())
        local scene = ui.scene(target)
        for y = 1, high do
            for x = 1, wide do
                local cellX = left + (x - 1) * pixelWidth
                local cellY = top + (y - 1) * pixelHeight
                ui.fill(target, cellX, cellY, pixelWidth, pixelHeight, ui.hexColor(pixels[y][x]))
                -- Black on a black page: a dot in each says where the canvas is.
                if pixels[y][x] == "f" then
                    ui.text(target, cellX + pixelWidth - 1, cellY, "\183", ui.theme.panel,
                        colors.black)
                end
                scene:hotspot("px:" .. x .. ":" .. y, cellX, cellY, pixelWidth, pixelHeight)
            end
        end
        local side = left + wide * pixelWidth + (cover and 1 or 2)
        local realW, realH = cover and ui.COVER_WIDTH or ui.ICON_WIDTH,
            cover and ui.COVER_HEIGHT or ui.ICON_HEIGHT
        if side + realW - 1 <= width then
            ui.text(target, side, top, "Real", ui.theme.muted)
            ui.icon(target, side, top + 1, painted(), realW, realH)
            ui.text(target, side, top + realH + 2, "Pen", ui.theme.muted)
            ui.fill(target, side, top + realH + 3, 4, 1, ui.hexColor(pen))
        end
        local paletteY = top + high * pixelHeight + (pixelHeight > 1 and 0 or (cover and 0 or 1))
        local swatch = math.max(1, math.floor((width - 2) / 8))
        for index = 1, 16 do
            local digit = ICON_HEX:sub(index, index)
            local x = 2 + ((index - 1) % 8) * swatch
            local y = paletteY + math.floor((index - 1) / 8)
            local color = ui.hexColor(digit)
            ui.fill(target, x, y, swatch, 1, color)
            if digit == pen then
                ui.text(target, x + math.floor((swatch - 1) / 2), y, "\7", ui.inkOn(color), color)
            end
            scene:hotspot("pen:" .. digit, x, y, swatch, 1)
        end
        if paletteY + 2 < height - 1 then
            ui.text(target, 2, paletteY + 2, ui.truncate("Two colours to a block", width - 2),
                ui.theme.muted)
        end
        scene:button("cancel", 2, height - 1, 8, 2, "Cancel", { background = ui.theme.panel })
        scene:button("fill", 11, height - 1, 6, 2, "Fill", { background = ui.theme.panel })
        scene:button("done", 18, height - 1, width - 18, 2, "Done",
            { background = ui.theme.success, foreground = colors.black })
        local action = scene:wait({ drag = true, flash = false,
            keys = keyBindings({ enter = "done", escape = "cancel" }) })
        if action == "done" then return painted() end
        if action == "cancel" or action == "__terminate" then return nil end
        if action == "fill" then
            for y = 1, high do for x = 1, wide do pixels[y][x] = pen end end
        end
        local chosen = action and action:match("^pen:(%x)$")
        if chosen then pen = chosen end
        local x, y = (action or ""):match("^px:(%d+):(%d+)$")
        if x then
            x, y = tonumber(x), tonumber(y)
            pixels[y][x] = pen
            keepTwo(math.floor((x - 1) / 2), math.floor((y - 1) / 3), pen)
        end
    end
end

-- Tabs, 12.0 ----------------------------------------------------------------------
-- Every program with more than one part puts them in a floating bar along
-- the bottom: a pill that stops short of both sides and of the bottom row.
-- 12.0 Final: a program has the tabs it needs -- two, three, four -- and the
-- bar shows them all. Only past four does "More" appear, holding the rest on
-- a page with a search. `tabs` is a list of { id = , label = , short = ,
-- hint = }; tapping one returns "tab:<id>", More returns "tab:more". The
-- bar is always in the main colour: `accent` is accepted from programs
-- written before it and no longer used.
--
-- Home is the mark at the top left, drawn as "<PUMPE" over the phone's own
-- status bar: it returns "home", which every app with tabs takes as "leave".
--
-- Only scene:hotspot and the target's size are used for the hit areas, so a
-- test can run this exact function against a stub scene.
ui.TAB_COUNT = 4

-- How many tabs the bar shows, and whether More is needed for the rest.
local function tabsShown(tabs, wide)
    if #tabs <= ui.TAB_COUNT then return #tabs, false end
    -- FoxyOS 19: a console has the room for five or six, and nothing in More
    -- that is not a tab.
    if wide then
        local room = 0
        for _, tab in ipairs(tabs) do room = room + #tostring(tab.label or tab.id) + 2 end
        if room <= wide then return #tabs, false end
    end
    return ui.TAB_COUNT - 1, true
end

-- The row the bar sits on, and the last row a page can use above it.
function ui.tabRow(target)
    local _, height = surface(target).getSize()
    -- FoxyOS 18: tabs down a sidebar leave the bottom rows to the page.
    if sidebars[surface(target)] then return height + 1 end
    return height - 1
end

function ui.contentBottom(target)
    return ui.tabRow(target) - 1
end

-- Which tab lights up: the page's own, or More for anything behind it.
local function litTab(tabs, active, wide)
    for index = 1, (tabsShown(tabs, wide)) do
        if tabs[index].id == active then return active end
    end
    return "more"
end

local function fitLabel(tab, room)
    local label = tostring(tab.label or tab.id)
    if #label > room and tab.short then label = tostring(tab.short) end
    return label:sub(1, math.max(1, room))
end

-- FoxyOS 18: the tabs down a window's sidebar. Every tab fits -- two rows
-- each while there is room, one each after that -- plus More when the bar
-- would have had it, for whatever More holds besides the tabs. A tap on the
-- sidebar arrives left of the screen, at x of 0 or less.
local function sideBar(scene, target, tabs, active, side)
    local onto, left, top = side.open()
    if not onto then return false end
    local width, height = side.width or 10, select(2, target.getSize())
    local shown = {}
    for index, tab in ipairs(tabs) do shown[index] = tab end
    if #tabs > ui.TAB_COUNT then shown[#shown + 1] = { id = "more", label = "More" } end
    local x0 = left - width
    ui.fill(onto, x0, top, width, height, ui.theme.panel)
    local step = #shown * 2 <= height - 1 and 2 or 1
    local shade, ink = ui.theme.accent, ui.theme.accentInk or ui.inkOn(ui.theme.accent)
    for index, tab in ipairs(shown) do
        local row = 1 + (index - 1) * step + (step == 2 and 1 or 0)
        if row > height then break end
        local on = tab.id == active
        if on then ui.fill(onto, x0 + 1, top + row - 1, width - 2, 1, shade) end
        ui.text(onto, x0 + 2, top + row - 1, fitLabel(tab, width - 3),
            on and ink or ui.theme.ink, on and shade or ui.theme.panel)
        scene:hotspot("tab:" .. tab.id, 1 - width, row, width, 1)
    end
    return true
end

-- How wide each tab is: as wide as its name, FoxyOS 19, with what is over
-- shared out -- not an equal slot each, which cut "Companies" to "Compani"
-- beside "Till". Names that still do not fit give way to their short ones,
-- the longest first.
local function tabWidths(tabs, room)
    local labels, total = {}, 0
    for index, tab in ipairs(tabs) do
        labels[index] = tostring(tab.label or tab.id)
        total = total + #labels[index] + 2
    end
    local function shrink(floor)
        while total > room do
            local longest
            for index, tab in ipairs(tabs) do
                local short = floor and labels[index]:sub(1, -2) or tab.short and tostring(tab.short)
                if short and #short < #labels[index] and #short > 0
                    and (not longest or #labels[index] > #labels[longest]) then longest = index end
            end
            if not longest then return end
            local was = #labels[longest]
            labels[longest] = floor and labels[longest]:sub(1, -2) or tostring(tabs[longest].short)
            total = total - was + #labels[longest]
        end
    end
    -- One space between names is still two names; only then short forms, and
    -- letters off the end last of all.
    local pad = 2
    if total > room and total - #tabs <= room then pad, total = 1, total - #tabs end
    if total > room then
        shrink(false)
        if total > room and total - #tabs <= room then pad, total = 1, total - #tabs end
        if total > room then
            pad, total = 1, total - #tabs
            shrink(true)
        end
    end
    local widths, spare = {}, math.max(0, room - total)
    for index in ipairs(tabs) do
        widths[index] = #labels[index] + pad + math.floor(spare / #tabs)
            + (index <= spare % #tabs and 1 or 0)
    end
    return widths, labels
end

function ui.tabBar(scene, target, tabs, active, accent, options)
    target = surface(target)
    local side = sidebars[target]
    if side and sideBar(scene, target, tabs, active, side) then return end
    local width, height = target.getSize()
    local y = height - 1
    local shown = {}
    local wide = options and options.all and width or nil
    local count, more = tabsShown(tabs, wide)
    for index = 1, count do shown[index] = tabs[index] end
    if more then shown[#shown + 1] = { id = "more", label = "More", short = "..." } end
    local lit = litTab(tabs, active, wide)
    local shade, ink = ui.theme.accent, ui.theme.accentInk or ui.inkOn(ui.theme.accent)
    -- Every screen in ComputerCraft can paint; a test's stand-in for one
    -- may only know its size, and then only the tap areas matter.
    local paint = type(target.setBackgroundColor) == "function"
    if paint then
        ui.fill(target, 1, height, width, 1, ui.theme.background)
        ui.fill(target, 1, y, width, 1, ui.theme.background)
        ui.box(target, 1, y, width, 1, ui.theme.panel)
    end
    local widths, labels = tabWidths(shown, width)
    local x = 1
    for index, tab in ipairs(shown) do
        local slot, label = widths[index], labels[index]
        local on = tab.id == lit
        if paint then
            if on then ui.box(target, x, y, slot, 1, shade) end
            ui.text(target, x + math.floor((slot - #label) / 2), y, label,
                on and ink or ui.theme.ink, on and shade or ui.theme.panel)
        end
        scene:hotspot("tab:" .. tab.id, x, y, slot, 2)
        x = x + slot
    end
    -- A PUMPE app goes home from its top left corner. A kiosk or a server
    -- is not inside anything, so it has no home to go to.
    if not (options and options.home == false) then
        if not (phoneStyle and backMark(scene, "home")) then
            scene:button("home", 1, 1, 1, 1, "<", {
                background = shade, foreground = ink, flash = false,
            })
            scene:hotspot("home", 2, 1, 6, 1)
        end
    end
end

-- Everything More holds: the parts the bar has no room for, then whatever
-- the program adds (`spec.more`, each { id = , label = , hint = }).
local function moreEntries(spec)
    local entries = {}
    local count = tabsShown(spec.list or {})
    for index, tab in ipairs(spec.list or {}) do
        entries[#entries + 1] = { id = "tab:" .. tab.id, label = tab.label,
            hint = tab.hint, main = index <= count }
    end
    for _, extra in ipairs(spec.more or {}) do
        entries[#entries + 1] = { id = extra.id, label = extra.label,
            hint = extra.hint, words = extra.words }
    end
    return entries
end

-- Search, the way Easy Deployment's works: every word typed has to be
-- somewhere, and a label that starts with it comes first.
function ui.searchEntries(entries, query)
    local results = {}
    for order, entry in ipairs(entries) do
        local label = string.lower(tostring(entry.label or ""))
        local everything = label .. " " .. string.lower(tostring(entry.hint or "")
            .. " " .. tostring(entry.words or ""))
        local score = 0
        for word in string.lower(query or ""):gmatch("%S+") do
            if label:sub(1, #word) == word then
                score = score + 3
            elseif (" " .. label):find(" " .. word, 1, true) then
                score = score + 2
            elseif everything:find(word, 1, true) then
                score = score + 1
            else
                score = nil
                break
            end
        end
        if score then results[#results + 1] = { entry = entry, score = score,
            order = order } end
    end
    table.sort(results, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.order < b.order
    end)
    local out = {}
    for index, result in ipairs(results) do out[index] = result.entry end
    return out
end

-- The More page. With nothing typed it suggests everything behind More;
-- typing searches every part of the program, the ones on the bar too.
-- Returns "tab:<id>", an extra's id, "home" or "__terminate".
function ui.moreMenu(target, spec)
    target = surface(target)
    local query, selected = "", 1
    local entries = moreEntries(spec)
    while true do
        local width, height = target.getSize()
        local list
        if query:match("%S") then
            list = ui.searchEntries(entries, query)
        else
            list = {}
            for _, entry in ipairs(entries) do
                if not entry.main then list[#list + 1] = entry end
            end
        end
        selected = math.max(1, math.min(selected, #list))
        ui.clear(target)
        ui.header(target, spec.title or "More", spec.subtitle or "Everything else")
        local scene = ui.scene(target)
        ui.fill(target, 2, 5, width - 2, 1, ui.theme.panel)
        local shown = #query > width - 7 and query:sub(-(width - 7)) or query
        ui.text(target, 3, 5, query == "" and "Search..." or ("> " .. shown .. "_"),
            query == "" and ui.theme.muted or ui.theme.ink, ui.theme.panel)
        scene:hotspot("search", 2, 5, width - 2, 1)
        ui.text(target, 2, 7, query:match("%S")
            and (#list == 0 and "Nothing matches" or "Results") or "Suggested",
            ui.theme.muted)
        local rows = height >= 16 and 2 or 1
        local top, bottom = 8, ui.contentBottom(target)
        local room = math.max(1, math.floor((bottom - top + 1) / rows))
        local first = math.max(1, math.min(selected - room + 1, #list - room + 1))
        for index = first, math.min(#list, first + room - 1) do
            local entry = list[index]
            local y = top + (index - first) * rows
            local on = index == selected
            local background = on and ui.theme.accentDark or ui.theme.panel
            ui.fill(target, 2, y, width - 2, rows, background)
            ui.text(target, 3, y, ui.truncate(tostring(entry.label), width - 4),
                ui.theme.ink, background)
            if rows == 2 and entry.hint then
                ui.text(target, 3, y + 1, ui.truncate(tostring(entry.hint), width - 4),
                    ui.theme.muted, background)
            end
            scene:hotspot("pick:" .. index, 2, y, width - 2, rows)
        end
        ui.tabBar(scene, target, spec.list or {}, "more", nil,
            { home = spec.home })
        local action = scene:wait({
            keys = keyBindings({ up = "up", down = "down", enter = "open",
                numPadEnter = "open", backspace = "erase" }),
            onChar = function(character) return "typed:" .. character end,
        })
        local typed = action and action:match("^typed:(.)$")
        local picked = tonumber(action and action:match("^pick:(%d+)$"))
        if typed then
            query, selected = query .. typed, 1
        elseif action == "erase" then
            if query == "" then return "tab:" .. (spec.active or "more") end
            query, selected = query:sub(1, -2), 1
        elseif action == "up" then
            selected = math.max(1, selected - 1)
        elseif action == "down" then
            selected = math.min(#list, selected + 1)
        elseif action == "open" and list[selected] then
            return list[selected].id
        elseif picked and list[picked] then
            return list[picked].id
        elseif action == "search" then
            -- Somebody holding a pocket computer taps rather than types.
            local _, item = ui.input(target, "Search", {
                hint = spec.title or "More", initial = query, allowSpace = true,
                suggest = function(value)
                    local found = {}
                    for index, entry in ipairs(ui.searchEntries(entries, value)) do
                        if index > 4 then break end
                        found[index] = { label = entry.label, detail = entry.hint,
                            id = entry.id }
                    end
                    return found
                end,
            })
            if item and item.id then return item.id end
        elseif action == "tab:more" or action == "__tick" or action == "__idle"
            or action == "__wake" then
            -- Already here.
        elseif action then
            return action
        end
    end
end

-- A tapped tab, with More opened and answered. Programs that run their own
-- loop pass every action through this; it hands back "tab:<id>" for the page
-- to go to, or whatever else was chosen.
function ui.resolveTab(target, action, spec)
    if action ~= "tab:more" then return action end
    return ui.moreMenu(target, spec)
end

-- Runs a program made of tab pages. `spec.pages[id]` draws its page with the
-- tab bar -- it is handed `spec` itself, which carries `list`, `active` and
-- `color` for ui.tabBar -- and returns what was tapped. "tab:<id>" moves to
-- that page; More (only there past four tabs) opens the More page; anything
-- else leaves and is returned.
--
-- A tab named in `spec.once` is a thing to do rather than a place to be --
-- write a message, place a call. It runs, and the tab before it comes back.
-- So is an entry of `spec.more` with a function in `spec.actions`, which
-- only More reaches: a program with four tabs or fewer puts its actions on
-- its pages.
function ui.runTabs(spec)
    local first = spec.list[1].id
    local tab, previous = spec.start or first, nil
    while not spec.running or spec.running() do
        spec.active = tab
        -- A chance to relabel the tabs -- an unread count -- each time.
        if spec.refresh then spec.refresh(spec) end
        local switched = spec.pages[tab](spec)
        if switched == "tab:more" then
            switched = ui.moreMenu(spec.target, spec)
            local run = spec.actions and spec.actions[switched]
            if run then
                run(spec)
                switched = "tab:" .. tab
            end
        end
        local once = spec.once and spec.once[tab]
        if once then switched = "tab:" .. (previous or first) end
        local nextTab = type(switched) == "string"
            and switched:match("^tab:(.+)$")
        if not nextTab or not spec.pages[nextTab] then return switched end
        if not once then previous = tab end
        tab = nextTab
    end
end

-- Beta Updates, FoxyOS 15.1, on any device. Signed up, the device takes
-- each beta by itself as it comes out -- before it has been tested -- the
-- way it takes a release; leaving keeps the beta it has until the full
-- release, which is newer, arrives. `spec`: version (what it runs), kind
-- ("server", "kiosk"...), warning (a line in yellow: the Bank says every
-- Pocket uses it).
function ui.betaUpdates(target, root, spec)
    target = surface(target)
    spec = spec or {}
    local kind = tostring(spec.kind or "device")
    while true do
        local width, height = target.getSize()
        local joined = util.betaJoined(root)
        local onBeta = util.isBetaVersion(spec.version)
        ui.clear(target)
        ui.header(target, "Beta Updates", joined and "Signed up" or "Not signed up",
            util.formatClock())
        local y = 4
        y = y + ui.wrappedText(target, 2, y, joined
            and ("This " .. kind .. " installs each beta by itself as it comes out.")
            or ("Get the next FoxyOS before everybody else. Betas come before"
                .. " testing is done, so things can break."), width - 2, 3, ui.theme.ink) + 1
        if spec.version then
            ui.text(target, 2, y, ui.truncate("Running v" .. tostring(spec.version)
                .. (onBeta and "  (a beta)" or ""), width - 2),
                onBeta and ui.theme.warning or ui.theme.muted)
            y = y + 2
        end
        if spec.warning and y + 2 < height - 3 then
            ui.wrappedText(target, 2, y, spec.warning, width - 2,
                math.max(1, height - 4 - y), ui.theme.warning)
        end
        local scene = ui.scene(target)
        local half = math.floor((width - 3) / 2)
        scene:button(joined and "leave" or "join", 2, height - 2, half, 2,
            joined and "Leave" or "Sign up", { background = joined
                and ui.theme.danger or ui.theme.success,
                foreground = joined and ui.inkOn(ui.theme.danger) or colors.black })
        scene:button("back", 3 + half, height - 2, width - 3 - half, 2, "Back",
            { background = ui.theme.panel })
        local action = scene:wait()
        if action == "back" or action == "__terminate" then return end
        if action == "join" and ui.confirm(target, "Sign up?", "This " .. kind
            .. " will install betas by itself. Leave any time.", "Sign up", "Back") then
            util.setBetaJoined(root, true)
            ui.message(target, "success", "Signed up", "Betas install here by themselves", 1.4)
        elseif action == "leave" and ui.confirm(target, "Leave?", onBeta
            and "It keeps this beta until the full release comes out."
            or "No more betas here.", "Leave", "Stay") then
            util.setBetaJoined(root, false)
            ui.message(target, "success", "Left Beta Updates", onBeta
                and "The full release replaces this beta" or nil, 1.4)
        end
    end
end

-- A server's dashboard, 12.0. Every server shows the same three tabs --
-- Status (its numbers and state), Activity (everything it logged) and
-- Server (what can be done to it). A server describes itself; this draws it.
--
-- spec: target, title, subtitle (string or function), cards() -> list of
-- { label, value, color }, lines() -> list of { text, color }, activity
-- (newest first: { time, text, color }), actions (list, or a function
-- returning one, of { id, label, hint, color, run } -- run returns true to
-- stop), root (a folder for the main colour; none for the Bank and Vault),
-- tick() on every tick, tickRate, running(). FoxyOS 15.1: betaRoot (where
-- this server keeps its Beta Updates sign-up; root when not given), version
-- and betaWarning, or beta = false for a server that follows another.
-- Figures side by side in boxes, the numbers big. cards: { label, value,
-- colour }. Returns the row under them, with a blank one between.
function ui.stats(target, y, cards)
    target = surface(target)
    if #cards == 0 then return y end
    local width = target.getSize()
    local each = math.floor((width - 1 - #cards) / #cards)
    for index, card in ipairs(cards) do
        local x = 2 + (index - 1) * (each + 1)
        local wide = index == #cards and width - x or each
        local value, color = tostring(card[2]), card[3] or ui.theme.accent
        ui.box(target, x, y, wide, 4, ui.theme.panel)
        ui.text(target, x + 1, y, ui.truncate(tostring(card[1]), wide - 2), ui.theme.muted,
            ui.theme.panel)
        if ui.bigWidth(value) <= wide - 2 then
            ui.big(target, x + 1, y + 2, value, color)
        else
            ui.text(target, x + 1, y + 2, ui.truncate(value, wide - 2), color, ui.theme.panel)
        end
    end
    return y + 5
end

function ui.serverTabs(spec)
    local target = surface(spec.target)
    local blink = true
    local function actionList()
        local list = type(spec.actions) == "function" and spec.actions() or spec.actions or {}
        if spec.root then
            list[#list + 1] = { id = "__color", label = "Main colour",
                hint = "How this server looks", color = ui.theme.accent,
                run = function() ui.pickMainColor(target, spec.root,
                    spec.colorTitle or "Server colour") end }
        end
        local betaRoot = spec.betaRoot or spec.root
        if betaRoot and spec.beta ~= false then
            local joined = util.betaJoined(betaRoot)
            list[#list + 1] = { id = "__beta", label = joined and "Beta: on"
                or "Beta Updates", hint = "Get what is next first",
                color = joined and ui.theme.success or ui.theme.panel,
                run = function() ui.betaUpdates(target, betaRoot, { kind = "server",
                    version = spec.version, warning = spec.betaWarning }) end }
        end
        return list
    end
    local function run(id, terminated)
        for _, entry in ipairs(actionList()) do
            if entry.id == id then return entry.run(terminated) end
        end
    end
    local function header()
        local subtitle = type(spec.subtitle) == "function" and spec.subtitle()
            or spec.subtitle or ""
        ui.header(target, spec.title, subtitle, util.formatClock(blink))
    end
    -- The end of every page: the bar, then the wait. Nil means redraw. A
    -- page of the server's own (spec.pages) answers its own buttons first.
    local function finish(scene, tabSpec, act)
        ui.tabBar(scene, target, tabSpec.list, tabSpec.active, nil, { home = false, all = true })
        local action = scene:wait({ tickRate = spec.tickRate or 0.5, flash = false,
            files = spec.files })
        blink = not blink
        if action == "__tick" or action == "__idle" then
            if spec.tick then spec.tick() end
            return nil
        end
        if action == "__terminate" then
            run("stop", true)
            return nil
        end
        if action and action:match("^tab:") then return action end
        if action and act and act(action, scene) then return nil end
        if action then run(action) end
        return nil
    end
    local function page(draw, act)
        return function(tabSpec)
            while not spec.running or spec.running() do
                ui.clear(target)
                header()
                local scene = ui.scene(target)
                draw(scene, target)
                local switched = finish(scene, tabSpec, act)
                if switched then return switched end
            end
        end
    end

    -- FoxyOS 19: the numbers big, the rest as pairs of words and figures, and
    -- what the server can do as rows that say what they do.
    local statusList, logList, doList = { offset = 0 }, { offset = 0 }, { offset = 0 }
    local status = page(function(scene)
        local bottom = ui.contentBottom(target)
        local y = 5
        y = ui.stats(target, y, spec.cards and spec.cards() or {})
        scene:list({ items = spec.lines and spec.lines() or {}, top = y, bottom = bottom,
            pitch = 1, state = statusList, draw = function(line, _, at, room)
                -- { "Bank", "Connected", colour }, or one line of words and its colour.
                if type(line[2]) == "string" then
                    local label = tostring(line[1])
                    ui.text(target, 2, at, label, ui.theme.muted)
                    local value = ui.truncate(line[2], room - #label - 3)
                    ui.text(target, room - #value, at, value, line[3] or ui.theme.ink)
                else
                    ui.text(target, 2, at, ui.truncate(tostring(line[1]), room - 2),
                        line[2] or ui.theme.ink)
                end
            end })
    end)

    local activity = page(function(scene)
        local bottom = ui.contentBottom(target)
        local list = spec.activity or {}
        scene:list({ items = list, top = 5, bottom = bottom, pitch = 1, state = logList,
            draw = function(item, _, y, room)
                local time = tostring(item.time or "")
                ui.text(target, 2, y, time, ui.theme.muted)
                ui.text(target, 3 + #time, y, ui.truncate(tostring(item.text), room - #time - 3),
                    item.color or ui.theme.ink)
            end })
        if #list == 0 then
            ui.empty(target, 5, bottom, "Nothing yet", "What this server does is written down here.")
        end
    end)

    local server = page(function(scene)
        scene:list({ items = actionList(), top = 5, bottom = ui.contentBottom(target), pitch = 3,
            gap = 1, state = doList, draw = function(entry, _, y, room)
                local danger = entry.color == ui.theme.danger
                scene:row(entry.id, 2, y, room - 2, { title = entry.label, detail = entry.hint or "",
                    mark = entry.color ~= ui.theme.panel and entry.color or ui.theme.muted,
                    ink = danger and ui.theme.danger or nil, right = not danger and "\16" or nil })
            end })
    end)

    -- FoxyOS 17: a server's own tabs, between Status and the Log. Each is
    -- { id, label, short, draw(scene, target), act(action, scene) }, and act
    -- returns true for a button it answered.
    local list = { { id = "status", label = "Status" } }
    local pages = { status = status, activity = activity, server = server }
    for _, extra in ipairs(spec.pages or {}) do
        list[#list + 1] = { id = extra.id, label = extra.label, short = extra.short }
        pages[extra.id] = page(extra.draw, extra.act)
    end
    list[#list + 1] = { id = "activity", label = "Activity", short = "Log" }
    list[#list + 1] = { id = "server", label = spec.serverLabel or "Server" }
    ui.runTabs({
        target = target, title = spec.title, subtitle = "Everything here",
        list = list, pages = pages, running = spec.running,
    })
end

-- Picking the main colour: every colour as a swatch, the choice shown at
-- once on a sample of the tab bar, kept only on Done.
function ui.pickMainColor(target, root, title)
    target = surface(target)
    local before, chosen = ui.mainColor, ui.mainColor
    while true do
        local width, height = target.getSize()
        ui.setMainColor(chosen)
        ui.clear(target)
        ui.header(target, title or "Main colour", "How this device looks")
        local scene = ui.scene(target)
        local columns = width >= 40 and 4 or 2
        local cellWidth = math.floor((width - 2 - (columns - 1)) / columns)
        local rows = math.ceil(#ui.MAIN_COLORS / columns)
        local top = 5
        local tall = height - top - 3 >= rows * 3 and 2 or height - top - 3 >= rows * 2 and 2 or 1
        local step = height - top - 3 >= rows * 3 and 3 or tall
        for index, entry in ipairs(ui.MAIN_COLORS) do
            local x = 2 + (index - 1) % columns * (cellWidth + 1)
            local y = top + math.floor((index - 1) / columns) * step
            ui.fill(target, x, y, cellWidth, tall, entry.color)
            ui.text(target, x + 1, y, entry.label:sub(1, cellWidth - 2), ui.inkOn(entry.color),
                entry.color)
            if entry.id == chosen then
                ui.text(target, x + cellWidth - 2, y, "\7", ui.inkOn(entry.color), entry.color)
            end
            scene:hotspot("color:" .. entry.id, x, y, cellWidth, tall)
        end
        local half = math.floor((width - 3) / 2)
        scene:button("cancel", 2, height - 1, half, 2, "Back", { background = ui.theme.panel })
        scene:button("done", 3 + half, height - 1, width - 3 - half, 2, "Done",
            { background = ui.theme.accent, foreground = ui.theme.accentInk or colors.black })
        local action = scene:wait()
        local picked = action and action:match("^color:(.+)$")
        if picked then
            chosen = picked
        elseif action == "done" then
            ui.saveMainColor(root, chosen)
            return chosen
        elseif action == "cancel" or action == "__terminate" or action == "home" then
            ui.setMainColor(before)
            return nil
        end
    end
end

function ui.progress(target, x, y, width, value, maximum, foreground, background)
    maximum = maximum == 0 and 1 or maximum
    local fraction = util.clamp((value or 0) / (maximum or 1), 0, 1)
    ui.fill(target, x, y, width, 1, background or colors.gray)
    ui.fill(target, x, y, math.floor(width * fraction + 0.5), 1,
        foreground or ui.theme.accent)
end

-- FoxyOS 19: a radio dial, five rows tall and `room` wide: a slider to tap
-- anywhere along ("dial:<frequency>", in tenths) and steps of a whole one and
-- a tenth ("down10", "down", "up", "up10").
ui.DIAL_LOW, ui.DIAL_HIGH = 875, 1080
function ui.dial(scene, x, y, room, frequency, tint)
    local target, span = scene.target, ui.DIAL_HIGH - ui.DIAL_LOW
    local at = math.floor((frequency - ui.DIAL_LOW) / span * (room - 1) + 0.5)
    ui.fill(target, x, y, room, 2, ui.theme.panel)
    for column = 0, room - 1 do
        if column == at then
            ui.fill(target, x + column, y, 1, 2, tint or ui.theme.accent)
        else
            ui.text(target, x + column, y, column % 5 == 0 and "\149" or "'", ui.theme.muted,
                ui.theme.panel)
        end
        scene:hotspot("dial:" .. (ui.DIAL_LOW + math.floor(column * span / (room - 1) + 0.5)),
            x + column, y, 1, 2)
    end
    local quarter = math.floor((room - 3) / 4)
    for index, step in ipairs({ { "down10", "\17\17" }, { "down", "\17" }, { "up", "\16" },
        { "up10", "\16\16" } }) do
        scene:button(step[1], x + (index - 1) * (quarter + 1), y + 3,
            index == 4 and (room - 3 * (quarter + 1)) or quarter, 2, step[2],
            { background = ui.theme.panel, flash = false })
    end
end

-- Where a press on the dial leaves it, round the end and back; or nil.
function ui.dialed(action, frequency)
    local steps = { down10 = -10, down = -1, up = 1, up10 = 10 }
    local value = tonumber(tostring(action or ""):match("^dial:(%d+)$"))
        or steps[action] and frequency + steps[action]
    if not value then return nil end
    if value < ui.DIAL_LOW then return ui.DIAL_HIGH end
    if value > ui.DIAL_HIGH then return ui.DIAL_LOW end
    return value
end

-- What a list is narrowed to: words along a row, the one that is on
-- underlined. Two rows tall. Each is "<id>:<option id>".
function ui.filters(scene, y, id, options, chosen)
    local target, x = scene.target, 2
    for _, option in ipairs(options) do
        local on = option.id == chosen
        ui.text(target, x, y, option.label, on and ui.theme.accent or ui.theme.muted)
        if on then
            ui.text(target, x, y + 1, string.rep("\131", #option.label), ui.theme.accent)
        end
        scene:hotspot(id .. ":" .. option.id, x, y, #option.label + 1, 2)
        x = x + #option.label + 2
    end
end

-- A panel with a coloured edge down its left side, rounded.
function ui.card(target, x, y, width, height, accent)
    target = surface(target)
    ui.box(target, x, y, width, height, ui.theme.panel)
    if width < 4 or height < 2 then
        ui.fill(target, x, y, 1, height, accent or ui.theme.accent)
        return
    end
    -- Half a cell of colour down the side.
    for row = y, y + height - 1 do
        block(target, x, row, { true, false, true, false, true }, accent or ui.theme.accent)
    end
end

function ui.wipe(target, title)
    target = surface(target)
    local width, height = target.getSize()
    target.setCursorBlink(false)
    for row = 1, height do
        ui.fill(target, 1, row, width, 1,
            row % 2 == 0 and ui.theme.panel or ui.theme.background)
        if row % 3 == 0 then sleep(0.01) end
    end
    if title then
        ui.center(target, math.max(1, math.floor(height / 2)), title,
            ui.theme.accent, ui.theme.background)
        sleep(0.15)
    end
    ui.clear(target)
end

-- A 3x5 block face, big enough to read as a logo on a 26 wide pocket
-- screen. Only the letters the product name needs are carried.
local GLYPHS = {
    P = { "###", "# #", "###", "#  ", "#  " },
    U = { "# #", "# #", "# #", "# #", "###" },
    M = { "# #", "###", "###", "# #", "# #" },
    E = { "###", "#  ", "###", "#  ", "###" },
    -- 12.0 Final: FOXY, for the end of the guide.
    F = { "###", "#  ", "## ", "#  ", "#  " },
    -- FoxyOS 12: POCKET, for the Pocket's start-up.
    C = { "###", "#  ", "#  ", "#  ", "###" },
    K = { "# #", "# #", "## ", "# #", "# #" },
    T = { "###", " # ", " # ", " # ", " # " },
    O = { "###", "# #", "# #", "# #", "###" },
    X = { "# #", "# #", " # ", "# #", "# #" },
    Y = { "# #", "# #", " # ", " # ", " # " },
    -- 12.0: digits, for the lock screen's clock.
    ["0"] = { "###", "# #", "# #", "# #", "###" },
    ["1"] = { " # ", "## ", " # ", " # ", "###" },
    ["2"] = { "###", "  #", "###", "#  ", "###" },
    ["3"] = { "###", "  #", " ##", "  #", "###" },
    ["4"] = { "# #", "# #", "###", "  #", "  #" },
    ["5"] = { "###", "#  ", "###", "  #", "###" },
    ["6"] = { "###", "#  ", "###", "# #", "###" },
    ["7"] = { "###", "  #", "  #", "  #", "  #" },
    ["8"] = { "###", "# #", "###", "# #", "###" },
    ["9"] = { "###", "# #", "###", "  #", "###" },
    [":"] = { "   ", " # ", "   ", " # ", "   " },
    [" "] = { "   ", "   ", "   ", "   ", "   " },
}
local GLYPH_WIDTH, GLYPH_HEIGHT = 3, 5

ui.wordmarkHeight = GLYPH_HEIGHT

-- Paints the first `count` letters of `word` as blocks, centred on the row
-- `y`. Returns false when a letter has no glyph or the screen cannot hold
-- the whole word, so callers can fall back to ordinary text.
function ui.wordmark(target, y, word, count, color)
    target = surface(target)
    local width, height = target.getSize()
    word = tostring(word or ""):upper()
    if word == "" then return false end
    local span = #word * (GLYPH_WIDTH + 1) - 1
    if span > width or y < 1 or y + GLYPH_HEIGHT - 1 > height then
        return false
    end
    for index = 1, #word do
        if not GLYPHS[word:sub(index, index)] then return false end
    end
    local left = math.floor((width - span) / 2) + 1
    for index = 1, math.min(count or #word, #word) do
        local glyph = GLYPHS[word:sub(index, index)]
        local x = left + (index - 1) * (GLYPH_WIDTH + 1)
        for row = 1, GLYPH_HEIGHT do
            for column = 1, GLYPH_WIDTH do
                if glyph[row]:sub(column, column) == "#" then
                    ui.fill(target, x + column - 1, y + row - 1, 1, 1,
                        color or ui.theme.accent)
                end
            end
        end
    end
    return true
end

-- Start-up sequence: the letters land one at a time, the finished word
-- blinks, then the tagline holds on its own. Small screens get the same
-- beats in plain text.
function ui.splash(target, word, tagline, options)
    target = surface(target)
    options = options or {}
    local width, height = target.getSize()
    local top = math.max(2, math.floor((height - GLYPH_HEIGHT) / 2))
    local color = options.color or ui.theme.accent
    local big = ui.wordmark(target, top, word, 0, color)
    local middle = math.max(1, math.floor(height / 2))

    local function frame(count)
        ui.clear(target)
        if big then
            ui.wordmark(target, top, word, count, color)
        else
            ui.center(target, middle, word:sub(1, count), ui.theme.ink)
        end
    end

    for count = 1, #tostring(word) do
        frame(count)
        sleep(options.step or 0.16)
    end
    for _ = 1, (options.blinks or 3) do
        ui.clear(target)
        sleep(0.15)
        frame(#tostring(word))
        sleep(0.15)
    end
    if tagline then
        ui.clear(target)
        ui.center(target, middle, tagline, ui.theme.ink)
        if options.footnote and middle + 2 <= height then
            ui.center(target, middle + 2, options.footnote, ui.theme.muted)
        end
        sleep(options.hold or 3)
    end
end

-- FoxyOS updates, FoxyOS 12 -----------------------------------------------------------
-- One screen on every device while a release comes down: FOXY in the middle,
-- blinking, and a thin bar along the bottom row, side to side, filling as the
-- files land -- grey on black, there if you look for it. When a device asks
-- before installing, the question slides up over the same screen.

-- Where FOXY sits: high enough that the question fits under it.
local function updateWordTop(height)
    return math.max(1, math.min(math.floor((height - GLYPH_HEIGHT) / 2), height - 15))
end

function ui.updateFrame(target, fraction, lit, note)
    target = surface(target)
    local width, height = target.getSize()
    ui.fill(target, 1, 1, width, height, ui.theme.background)
    local top = updateWordTop(height)
    if not ui.wordmark(target, top, "FOXY", nil,
        lit and ui.theme.accent or ui.theme.background) then
        ui.center(target, math.max(1, math.floor(height / 2)), "Foxy",
            lit and ui.theme.accent or ui.theme.panel, ui.theme.background)
    elseif note and top + GLYPH_HEIGHT + 1 < height then
        ui.center(target, top + GLYPH_HEIGHT + 1, ui.truncate(tostring(note), width - 2),
            ui.theme.panel, ui.theme.background)
    end
    local filled = math.floor(width * util.clamp(tonumber(fraction) or 0, 0, 1) + 0.5)
    if filled > 0 then ui.fill(target, 1, height, filled, 1, ui.theme.panel) end
end

-- Runs `work(progress)` with the screen up. `progress(fraction, note)` moves
-- the bar. Returns what `work` returned. FoxyOS 18.3.1: every device plays
-- the Pocket's circles while a release comes down (ui.pocketUpdating, below),
-- where it used to blink FOXY.
function ui.updating(target, work, note)
    return ui.pocketUpdating(target, work, note)
end

-- The question, once a release is down. It rises from the bottom of the
-- download screen, under FOXY: the release and its version, what it is, and
-- two buttons, one over the other. `info` is { title, version, what }.
-- True installs it; false throws the download away.
-- `timeout`, FoxyOS 18.2: seconds before nobody answering counts as Cancel.
-- `auto`, FoxyOS 18.3.1: seconds before nobody answering counts as Install,
-- counted down on the screen. Cancel is the one way to say no.
function ui.updateReady(target, info, timeout, auto)
    target = surface(target)
    local width, height = target.getSize()
    local wordTop = updateWordTop(height)
    -- FoxyOS 14: a Pocket asks under POCKET.
    local drawn = ui.wordmark(target, wordTop, info.word or "FOXY", nil, ui.theme.accent)
    local panelTop = drawn and math.max(wordTop + GLYPH_HEIGHT + 1, height - 9)
        or math.max(1, height - 9)
    local frames = 6
    for step = 1, frames do
        local y = height - math.floor((height - panelTop + 1) * step / frames) + 1
        ui.fill(target, 1, y, width, height - y + 1, ui.theme.panel)
        sleep(0.04)
    end
    local function line(y, text, color)
        if y >= panelTop and y <= height then
            ui.center(target, y, ui.truncate(tostring(text or ""), width - 2),
                color, ui.theme.panel)
        end
    end
    line(height - 8, info.title or "FoxyOS", ui.theme.ink)
    line(height - 7, "Version " .. tostring(info.version or "?"), ui.theme.muted)
    line(height - 6, info.what, ui.theme.muted)
    local installAt = tonumber(auto) and util.nowMs() + tonumber(auto) * 1000
    local deadline = not installAt and tonumber(timeout) and util.nowMs() + tonumber(timeout) * 1000
    while true do
        if installAt then
            local left = math.max(0, math.ceil((installAt - util.nowMs()) / 1000))
            if height - 5 >= panelTop then ui.fill(target, 1, height - 5, width, 1, ui.theme.panel) end
            line(height - 5, "Installing by itself in " .. left .. "s", ui.theme.accent)
            if left <= 0 then return true end
        end
        local scene = ui.scene(target)
        scene:button("install", 2, height - 4, width - 2, 2, "Install",
            { background = ui.theme.accent, foreground = ui.theme.accentInk })
        scene:button("cancel", 2, height - 1, width - 2, 2, "Cancel & Delete",
            { background = ui.theme.background, foreground = ui.theme.ink })
        local action = scene:wait({ tickRate = (deadline or installAt) and 1 or nil })
        if action == "install" then return true end
        if action == "cancel" or action == "__terminate" then return false end
        if deadline and util.nowMs() >= deadline then return false end
    end
end

-- FoxyOS 18.2: every update asks first, on every device. At start-up --
-- nothing else on the screen yet -- it is ui.updateReady, the whole screen;
-- a check while the device is running is a banner over whatever it shows,
-- answered there, so neither takes the other's taps. Nobody answering by
-- opts.timeout is a no for now. FoxyOS 18.3.1: with opts.auto it is a yes --
-- updates install by themselves again, after that many seconds to say no.
-- True to install.
function ui.askUpdate(target, info, opts)
    target = surface(target)
    opts = opts or {}
    if not opts.banner then return ui.updateReady(target, info, opts.timeout, opts.auto) end
    local answer
    local installAt = tonumber(opts.auto) and util.nowMs() + tonumber(opts.auto) * 1000
    local function body()
        if not installAt then return "Downloaded. Install it now?" end
        return "Installing in " .. math.max(0, math.ceil((installAt - util.nowMs()) / 1000))
            .. "s unless you cancel"
    end
    local function draw(where, drop)
        return ui.topBanner(where, {
            title = tostring(info.title or "FoxyOS") .. " " .. tostring(info.version or ""),
            body = body(), color = ui.theme.accent,
            buttons = { { id = "install", label = "Install", color = ui.theme.success },
                { id = "cancel", label = "Cancel & Delete", color = ui.theme.panel } },
        }, drop)
    end
    local layout = draw(target, 1)
    ui.setOverlay({ target = target, top = layout.top, bottom = layout.bottom,
        buttons = layout.buttons, draw = function(where) draw(where, 1) end,
        tap = function(id)
            answer = id == "install"
            ui.setOverlay(nil)
        end })
    local deadline = installAt or util.nowMs() + (tonumber(opts.timeout) or 600) * 1000
    while answer == nil and util.nowMs() < deadline do
        sleep(0.5)
        -- The countdown, kept current on top of whatever is under it.
        if answer == nil and installAt then pcall(draw, target, 1) end
    end
    if answer == nil then
        ui.setOverlay(nil)
        return installAt ~= nil
    end
    return answer == true
end

-- The Pocket, FoxyOS 14 ---------------------------------------------------------------
-- A circle of the theme colour opens from the middle until it covers the
-- screen, then black opens the same way over it -- three times -- and
-- POCKET lands on black, then what it runs on. The same circles play while
-- a Pocket downloads a release, and for fifteen seconds while it installs.
-- FoxyOS 18.3.1: and on every other device too, in its own main colour.

-- One circle opening from the middle, in `color`, over whatever is there.
-- `after()`, when given, draws on top of every frame.
function ui.circleWipe(target, color, after)
    target = surface(target)
    local width, height = target.getSize()
    local cx, cy = (width + 1) / 2, (height + 1) / 2
    -- Rows are about half again as tall as columns are wide.
    local reach = math.sqrt((width / 2) ^ 2 + (height * 0.75) ^ 2) + 1
    for frame = 1, ui.CIRCLE_FRAMES do
        local radius = reach * frame / ui.CIRCLE_FRAMES
        for y = 1, height do
            local dy = (y - cy) * 1.5
            local span = radius * radius - dy * dy
            if span > 0 then
                local half = math.sqrt(span)
                local left = math.max(1, math.ceil(cx - half))
                local right = math.min(width, math.floor(cx + half))
                if right >= left then
                    ui.fill(target, left, y, right - left + 1, 1, color)
                end
            end
        end
        if after then after() end
        sleep(ui.CIRCLE_STEP)
    end
end
ui.CIRCLE_FRAMES, ui.CIRCLE_STEP = 7, 0.05

-- Rounds of circles: the colour, then black.
function ui.circles(target, rounds, after)
    for _ = 1, rounds or 3 do
        ui.circleWipe(target, ui.theme.accent, after)
        ui.circleWipe(target, colors.black, after)
    end
end

-- The Pocket starting: three rounds, POCKET on black, then what it runs on.
function ui.pocketStart(target, version)
    target = surface(target)
    ui.circles(target, 3)
    local width, height = target.getSize()
    ui.fill(target, 1, 1, width, height, colors.black)
    local top = math.max(2, math.floor((height - GLYPH_HEIGHT) / 2))
    if not ui.wordmark(target, top, "POCKET", nil, ui.theme.accent) then
        ui.center(target, math.floor(height / 2), "Pocket", ui.theme.accent,
            colors.black)
    end
    sleep(1)
    ui.fill(target, 1, 1, width, height, colors.black)
    ui.center(target, math.floor(height / 2), ui.truncate("Powered by FoxyOS "
        .. tostring(version or ""), width - 2), colors.white, colors.black)
    sleep(1.5)
end

-- The thin bar along the bottom, over the circles.
local function pocketBar(target, fraction)
    local width, height = target.getSize()
    local filled = math.floor(width * util.clamp(tonumber(fraction) or 0, 0, 1) + 0.5)
    if filled > 0 then ui.fill(target, 1, height, filled, 1, ui.theme.panel) end
end

-- ui.updating for a Pocket -- and, FoxyOS 18.3.1, for everything: circles
-- while `work(progress)` downloads.
function ui.pocketUpdating(target, work)
    target = surface(target)
    local fraction = 0
    local function progress(value) fraction = util.clamp(tonumber(value) or 0, 0, 1) end
    local results = { n = 0 }
    local function run() results = table.pack(work(progress)) end
    if type(parallel) == "table" and type(parallel.waitForAny) == "function" then
        parallel.waitForAny(run, function()
            while true do
                ui.circles(target, 1, function() pocketBar(target, fraction) end)
            end
        end)
    else
        run()
    end
    ui.fill(target, 1, 1, select(1, target.getSize()), select(2, target.getSize()),
        colors.black)
    return table.unpack(results, 1, results.n)
end

-- Installing: the circles for `seconds`, the bar filling as they go.
function ui.pocketInstalling(target, seconds)
    target = surface(target)
    local round = 2 * ui.CIRCLE_FRAMES * ui.CIRCLE_STEP
    local rounds = math.max(1, math.ceil((seconds or 15) / round))
    for done = 1, rounds do
        ui.circles(target, 1, function() pocketBar(target, (done - 1) / rounds) end)
    end
    pocketBar(target, 1)
end

-- The MyID Verifier, FoxyOS 12 ------------------------------------------------------
-- A kiosk types the MyID Code somebody says out loud and is told whether it
-- is a confirmed Digital ID, and whose. `ask(code)` puts it to the Bank and
-- returns its answer, or nil and why.
local VERIFY_WHY = {
    unknown = "No Digital ID has that code",
    pending = "The government has not confirmed it yet",
    rejected = "The government refused it",
    suspended = "Its account is suspended",
}

function ui.myIdVerifier(target, ask)
    target = surface(target)
    while true do
        local code = ui.input(target, "MyID code", { hint = "They say it: MY-....-....",
            mode = "code", maxLength = 10, minLength = 8 })
        if not code then return end
        local answer, err = ask(code)
        if not answer then
            ui.message(target, "error", "Not checked", err, 2)
        else
            local width, height = target.getSize()
            local color = answer.valid and ui.theme.success or ui.theme.danger
            local middle = math.max(5, math.floor(height / 2) - 2)
            ui.clear(target)
            ui.header(target, "MyID verifier", tostring(answer.code or code),
                util.formatClock())
            ui.fill(target, 1, middle - 2, width, 5, color)
            ui.center(target, middle - 1, answer.valid and "Valid" or "Not valid",
                ui.inkOn(color), color)
            ui.center(target, middle + 1, ui.truncate(answer.valid
                and tostring(answer.name) or (VERIFY_WHY[answer.status]
                or "Not a Digital ID"), width - 2), ui.inkOn(color), color)
            if answer.valid and answer.confirmed_day then
                ui.center(target, middle + 4, "Confirmed on day "
                    .. tostring(answer.confirmed_day), ui.theme.muted)
            end
            local scene = ui.scene(target)
            local half = math.floor((width - 3) / 2)
            scene:button("again", 2, height - 2, half, 2, "Check another",
                { background = ui.theme.accent, foreground = ui.theme.accentInk })
            scene:button("done", 3 + half, height - 2, width - 3 - half, 2, "Done",
                { background = ui.theme.panel })
            local action = scene:wait()
            if action ~= "again" then return end
        end
    end
end

-- FoxyOS 12: what every device calls its system -- the release's own name,
-- "FoxyOS 12" -- shown on every start-up screen.
function ui.osLabel(config)
    local name = type(config) == "table" and config.release_name or nil
    if type(name) == "string" and name:find("FoxyOS", 1, true) then return name end
    local major = type(config) == "table" and tostring(config.version or ""):match("^(%d+)")
    return "FoxyOS" .. (major and (" " .. major) or "")
end

function ui.boot(target, product, subtitle)
    target = surface(target)
    local width, height = target.getSize()
    ui.clear(target)
    local centerY = math.max(3, math.floor(height / 2) - 1)
    for step = 1, 4 do
        ui.clear(target)
        ui.center(target, centerY, product, ui.theme.ink)
        ui.center(target, centerY + 1, subtitle or "FoxyOS",
            ui.theme.muted)
        local barWidth = math.max(8, math.min(width - 6, 28))
        ui.progress(target, math.floor((width - barWidth) / 2) + 1,
            centerY + 3, barWidth, step, 4, ui.theme.accent, ui.theme.panel)
        sleep(0.09)
    end
end

-- FoxyOS 15: a notice is a banner across the middle of the screen, over
-- whatever was there, instead of a screen of its own. It opens from a line
-- drawn out from the centre; its border and its words are green when
-- something went right and red when it did not.
-- What each kind of message looks like. FoxyOS 19: only an error is red.
local MESSAGE_COLORS = {
    success = function() return ui.theme.success end,
    warning = function() return ui.theme.warning end,
    info = function() return ui.theme.accent end,
}

function ui.message(target, kind, title, body, duration)
    target = surface(target)
    local width, height = target.getSize()
    local color = MESSAGE_COLORS[kind] and MESSAGE_COLORS[kind]() or ui.theme.danger
    local inside = ui.theme.background

    -- FoxyOS 19: on a phone a message no longer stops everything until it has
    -- been read. It goes along the top of whatever comes next, and stays long
    -- enough to read -- longer when something went wrong.
    if phoneStyle then
        local lines = ui.wrap(title, width - 2)
        for _, line in ipairs(body and body ~= "" and ui.wrap(body, width - 2) or {}) do
            if #lines < 5 then lines[#lines + 1] = line end
        end
        local letters = #tostring(title or "") + #tostring(body or "")
        local seconds = math.max(tonumber(duration) or 1.4, kind == "success" and 1.8 or 2.6,
            letters / 24)
        toast = { target = target, lines = lines, color = color,
            until_ms = util.nowMs() + seconds * 1000 }
        return
    end

    -- Wrap first, then fit: the words sit inside a border with a space on
    -- either side, and the banner never grows past the screen.
    local left, right = 2, math.max(2, width - 1)
    local textWidth = math.max(4, right - left - 3)
    local titleLines = ui.wrap(title, textWidth)
    local bodyLines = body and body ~= "" and ui.wrap(body, textWidth) or {}
    local function bannerHeight() return 4 + #titleLines + #bodyLines end
    local function trimTo(lines)
        lines[#lines] = ui.truncate(lines[#lines] .. "..", textWidth)
    end
    while bannerHeight() > height and #bodyLines > 0 do
        table.remove(bodyLines)
        if #bodyLines > 0 then trimTo(bodyLines) end
    end
    while bannerHeight() > height and #titleLines > 1 do
        table.remove(titleLines)
        trimTo(titleLines)
    end
    local tall = math.min(height, bannerHeight())
    local top = math.max(1, math.floor((height - tall) / 2) + 1)
    local bottom = top + tall - 1
    local middle = math.floor((top + bottom) / 2)
    local span = right - left + 1

    -- A line drawn out from the centre...
    for step = 1, 3 do
        local reach = math.max(1, math.floor(span * step / 3))
        ui.fill(target, left + math.floor((span - reach) / 2), middle, reach, 1, color)
        sleep(0.03)
    end
    -- ...that opens into the banner.
    local opened = 0
    while true do
        local upper = math.max(top, middle - opened)
        local lower = math.min(bottom, middle + opened + 1)
        ui.fill(target, left, upper, span, lower - upper + 1, inside)
        ui.fill(target, left, upper, span, 1, color)
        ui.fill(target, left, lower, span, 1, color)
        if lower - upper > 1 then
            ui.fill(target, left, upper, 1, lower - upper + 1, color)
            ui.fill(target, right, upper, 1, lower - upper + 1, color)
        end
        if upper == top and lower == bottom then break end
        opened = opened + 1
        sleep(0.03)
    end
    local row = top + 2
    for _, line in ipairs(titleLines) do
        ui.center(target, row, line, color, inside)
        row = row + 1
    end
    for _, line in ipairs(bodyLines) do
        ui.center(target, row, line, color, inside)
        row = row + 1
    end
    sleep(duration or 0.8)
end

-- FoxyOS 16: a banner at the top of the screen in the look of a notice --
-- a border and a title in one colour -- with a line under the title and a
-- row of buttons. `drop`, from 0 to 1, slides it down from above the screen.
-- Returns what ui.setOverlay needs: the rows it covers and its buttons.
-- spec: title, body, color, buttons ({ id, label, color }).
function ui.topBanner(target, spec, drop)
    target = surface(target)
    local width = target.getSize()
    local color = spec.color or ui.theme.accent
    local inside = ui.theme.background
    local left, right = 2, math.max(2, width - 1)
    local span, tall = right - left + 1, 5
    local top = 1 - math.floor((1 - util.clamp(tonumber(drop) or 1, 0, 1)) * tall + 0.5)
    local function onScreen(row) return top + row - 1 >= 1 end
    local function at(row) return top + row - 1 end
    for row = 1, tall do
        if onScreen(row) then
            local edge = row == 1 or row == tall
            ui.fill(target, left, at(row), span, 1, edge and color or inside)
            ui.fill(target, left, at(row), 1, 1, color)
            ui.fill(target, right, at(row), 1, 1, color)
        end
    end
    if onScreen(2) then
        ui.text(target, left + 2, at(2), ui.truncate(tostring(spec.title or ""), span - 4),
            color, inside)
    end
    if onScreen(3) then
        ui.text(target, left + 2, at(3), ui.truncate(tostring(spec.body or ""), span - 4),
            ui.theme.muted, inside)
    end
    local buttons = {}
    local list = spec.buttons or {}
    local inner = span - 4
    local each = math.floor((inner - (#list - 1)) / math.max(1, #list))
    local x = left + 2
    for index, entry in ipairs(list) do
        local w = index == #list and (left + 2 + inner - x) or each
        local label = ui.truncate(tostring(entry.label), w)
        if onScreen(4) then
            ui.fill(target, x, at(4), w, 1, entry.color or ui.theme.panel)
            ui.text(target, x + math.floor((w - #label) / 2), at(4), label,
                ui.inkOn(entry.color or ui.theme.panel), entry.color or ui.theme.panel)
        end
        buttons[#buttons + 1] = { id = entry.id, x1 = x, y1 = at(4), x2 = x + w - 1,
            y2 = at(4) }
        x = x + w + 1
    end
    return { top = 1, bottom = math.max(1, at(tall)), buttons = buttons }
end

local function keyboardRows(mode)
    if mode == "integer" then return { "123", "456", "789", "-0<" } end
    if mode == "number" then return { "123", "456", "789", ".0<" } end
    if mode == "code" then return { "1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM<" } end
    -- 11.0, for FoxMail. Neither an address nor a sentence can be typed on
    -- the plain keyboard: it has no @, no full stop, no comma.
    if mode == "email" then
        return { "1234567890", "QWERTYUIOP", "ASDFGHJKL@", "ZXCVBNM._<" }
    end
    if mode == "text" then
        return { "1234567890", "QWERTYUIOP", "ASDFGHJKL'", "ZXCVBNM,.?<" }
    end
    -- FoxyOS 15: a web address, which can end in .shop.
    if mode == "domain" then
        return { "1234567890", "QWERTYUIOP", "ASDFGHJKL.", "ZXCVBNM-<" }
    end
    return { "1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM-_<" }
end

-- FoxyOS 16: Paste. A VerCode notification's Paste button puts the code
-- here, and the text box that is open takes it at once -- or, if none is,
-- the next one opened within a minute does. Then it is used up.
local clipboard = {}
function ui.paste(text)
    clipboard.text, clipboard.at = tostring(text or ""), util.nowMs()
end
local function takePaste()
    if not clipboard.text or util.nowMs() - (clipboard.at or 0) > 60000 then return nil end
    local text = clipboard.text
    clipboard.text = nil
    return text
end

-- Text fields, FoxyOS 19 --------------------------------------------------------------------
-- A field is what has been typed and where the cursor is in it. It is drawn
-- wrapped, so a long message is seen whole, and scrolls to keep the cursor
-- in sight once it is taller than its box. ui.input draws one on a screen of
-- its own; Scene:field draws one inside a page, to type where you are.
--
--   ui.field{ value, maxLength, mode, mask, placeholder, focused }

function ui.field(spec)
    spec = spec or {}
    local value = tostring(spec.value or "")
    return { value = value, cursor = #value, maxLength = spec.maxLength or 24, mode = spec.mode,
        mask = spec.mask, placeholder = spec.placeholder, focused = spec.focused == true, top = 1,
        lines = spec.lines, breaks = spec.breaks, clock = 0 }
end

-- The rows a field's text falls into at `width`, each { from, to } into it,
-- broken at spaces. The last column is kept for the cursor.
local function fieldRows(text, width)
    local room, rows, from = math.max(1, width - 1), {}, 1
    while true do
        -- A line that was ended with Enter, when it ends on this row.
        local stop = text:find("\n", from, true)
        while stop and stop - from <= room do
            rows[#rows + 1] = { from = from, to = stop }
            from = stop + 1
            stop = text:find("\n", from, true)
        end
        if #text - from + 1 <= room then break end
        local to
        for index = from + room, from, -1 do
            if text:sub(index, index) == " " then to = index break end
        end
        if not to or to - from < math.floor(room / 3) then to = from + room - 1 end
        rows[#rows + 1] = { from = from, to = to }
        from = to + 1
    end
    rows[#rows + 1] = { from = from, to = #text }
    return rows
end

local function cursorRow(rows, cursor)
    for index, row in ipairs(rows) do
        if cursor < row.to or index == #rows then return index, cursor - row.from + 1 end
        if cursor == row.to and rows[index + 1] and rows[index + 1].from > cursor + 1 then
            return index, cursor - row.from + 1
        end
    end
    return 1, 0
end

-- What a character becomes in a field that takes only some: nil for none.
local function fieldCharacter(field, character)
    local mode, value = field.mode, field.value
    if mode == "integer" then
        if character:match("%d") or (character == "-" and field.cursor == 0
            and value:sub(1, 1) ~= "-") then return character end
        return nil
    elseif mode == "number" then
        if character == "," then character = "." end
        if character:match("%d") or (character == "." and not value:find(".", 1, true)) then
            return character
        end
        return nil
    elseif mode == "code" then
        return character:match("%w") and string.upper(character) or nil
    elseif mode == "domain" then
        return character:match("[%w%.%-]") and string.lower(character) or nil
    end
    return character:match("[%c]") == nil and character or nil
end

-- Puts text in at the cursor. True if any of it went in.
function ui.fieldInsert(field, text)
    local added = false
    for index = 1, #text do
        local character = text:sub(index, index)
        character = field.breaks and character == "\n" and character
            or fieldCharacter(field, (character:gsub("[\r\n\t]", " ")))
        if character and #field.value < field.maxLength then
            field.value = field.value:sub(1, field.cursor) .. character
                .. field.value:sub(field.cursor + 1)
            field.cursor, added = field.cursor + 1, true
        end
    end
    field.full = not added and #field.value >= field.maxLength or nil
    typing.at = util.nowMs()
    return added
end

function ui.fieldBackspace(field)
    if field.cursor < 1 then return false end
    field.value = field.value:sub(1, field.cursor - 1) .. field.value:sub(field.cursor + 1)
    field.cursor, field.full = field.cursor - 1, nil
    return true
end

-- A key that moves or changes something in a field: true if it did.
local function fieldKey(field, code)
    if type(keys) ~= "table" then return false end
    local rows = fieldRows(field.value, field.width or 1000)
    local at, column = cursorRow(rows, field.cursor)
    if code == keys.backspace then return ui.fieldBackspace(field)
    elseif code == keys.delete and code then
        if field.cursor >= #field.value then return false end
        field.value = field.value:sub(1, field.cursor) .. field.value:sub(field.cursor + 2)
    elseif code == keys.left and code then field.cursor = math.max(0, field.cursor - 1)
    elseif code == keys.right and code then field.cursor = math.min(#field.value, field.cursor + 1)
    elseif code == keys.home and code then field.cursor = rows[at].from - 1
    elseif code == keys["end"] and code then
        field.cursor = at == #rows and #field.value or rows[at].to - 1
    elseif code == keys.up and code and at > 1 then
        field.cursor = math.min(rows[at - 1].from - 1 + column, rows[at - 1].to - 1)
    elseif code == keys.down and code and at < #rows then
        field.cursor = math.min(rows[at + 1].from - 1 + column, #field.value)
    else
        return false
    end
    return true
end

-- How many rows a field needs at `width`, up to `most`.
function ui.fieldHeight(field, width, most)
    return math.min(most or 1, #fieldRows(field.value, width))
end

-- The text of a field, `height` rows of it, on whatever is behind.
local function drawField(target, field, x, y, width, height, ink)
    field.width = width
    local text = field.mask and string.rep(field.mask, #field.value) or field.value
    local rows = fieldRows(text, width)
    local at, column = cursorRow(rows, field.cursor)
    if field.focused or not field.scroll then
        if at < field.top then field.top = at end
        if at > field.top + height - 1 then field.top = at - height + 1 end
    end
    field.top = math.max(1, math.min(field.top, math.max(1, #rows - height + 1)))
    if text == "" and field.placeholder then
        ui.text(target, x + (field.focused and 1 or 0), y,
            ui.truncate(field.placeholder, width - 1), ui.theme.muted)
    end
    for line = 1, height do
        local row = rows[field.top + line - 1]
        if row then
            ui.text(target, x, y + line - 1, (text:sub(row.from, row.to):gsub("\n", "")), ink, nil,
                width)
        end
    end
    if field.focused and field.clock % 2 == 0 then
        local under = text:sub(field.cursor + 1, field.cursor + 1)
        local cursorX, cursorY = x + math.min(column, width - 1), y + at - field.top
        ui.text(target, cursorX, cursorY, under:match("[^%s]") and under or " ",
            colors.black, ui.theme.accent)
    end
    -- More above or below than the box can show.
    if field.top > 1 then ui.text(target, x + width, y, "\30", ui.theme.accent) end
    if field.top + height - 1 < #rows then
        ui.text(target, x + width, y + height - 1, "\31", ui.theme.accent)
    end
    return rows
end

-- A field inside a page: a rounded box `width` wide whose bottom row is
-- `bottom`, growing upwards a row at a time, up to `most`, as it is typed
-- in. Focused, it takes what is typed: Scene:wait returns "__edit" for each
-- change, "submit:<id>" for Enter. Tapping it focuses it; with field.auto,
-- typing does too. `slim` gives it an edge above and below. Returns the row
-- its box starts on.
function Scene:field(id, field, x, bottom, width, most, slim)
    local rows = ui.fieldHeight(field, width - 3, (field.focused or field.value ~= "")
        and (most or 5) or 1)
    local top = bottom - rows + 1
    if slim then
        ui.box(self.target, x, top - 1, width, rows + 2, ui.theme.panel, { slim = true })
    else
        ui.box(self.target, x, top, width, rows, ui.theme.panel)
    end
    drawField(self.target, field, x + 1, top, width - 3, rows, ui.theme.ink)
    self:hotspot("field:" .. id, x, top, width, rows)
    self.fields = self.fields or {}
    self.fields[#self.fields + 1] = { id = id, field = field, x = x + 1, y = top, rows = rows }
    return slim and top - 1 or top
end

-- A chat, drawn from the newest up between `top` and `bottom`, `scroll`
-- bubbles back from the end. Each item is { lines, mine, background, ink },
-- or { lines, system = true } for a line in the middle; `by` goes over it,
-- and `buttons` ({ id, label, color }) under it. Returns whether there is
-- more above.
function ui.bubbles(scene, items, top, bottom, scroll)
    local target = scene.target
    local width = target.getSize()
    local y = bottom
    local index = #items - (scroll or 0)
    local newest = index
    while index >= 1 and y >= top do
        local item = items[index]
        local lines = item.lines
        if index < newest then y = y - 1 end
        if item.system then
            for line = #lines, 1, -1 do
                if y >= top then ui.center(target, y, lines[line], ui.theme.muted) end
                y = y - 1
            end
        else
            local widest = item.buttons and 9 or 0
            for _, line in ipairs(lines) do widest = math.max(widest, #line) end
            local wide, tall = widest + 2, #lines + (item.buttons and 1 or 0)
            local x = item.mine and (width - wide) or 2
            local first = y - tall + 1
            local background = item.background or (item.mine and ui.theme.accent or ui.theme.panel)
            local ink = item.ink or ui.inkOn(background)
            -- Rounded when all of it is on the screen; cut off at the top when not.
            local round = first >= top and not item.buttons
            if round then ui.box(target, x, first, wide, #lines, background) end
            for line, text in ipairs(lines) do
                local row = first + line - 1
                if row >= top then
                    if not round then ui.fill(target, x, row, wide, 1, background) end
                    ui.text(target, x + 1, row, text, ink, background)
                end
            end
            if item.buttons and y >= top then
                local each = math.floor((wide - #item.buttons + 1) / #item.buttons)
                local at = x
                for number, button in ipairs(item.buttons) do
                    local last = number == #item.buttons
                    local w = last and x + wide - at or each
                    scene:button(button.id, at, y, w, 1, button.label, { background = button.color,
                        foreground = ui.inkOn(button.color) })
                    at = at + w + 1
                end
            end
            y = first - 1
            if item.by and y >= top then
                ui.text(target, 2, y, ui.truncate(tostring(item.by), width - 3),
                    item.byInk or ui.theme.muted)
                y = y - 1
            end
        end
        index = index - 1
    end
    -- For the wheel: "older" is up, "newer" down.
    if index >= 1 then scene:hotspot("older", width, top - 1, 1, 1) end
    if (scroll or 0) > 0 then scene:hotspot("newer", width, top, 1, 1) end
    return index >= 1
end

-- The box at the bottom of a chat: what you type is in it as you type it, it
-- grows with it, and the button beside it sends. options: id ("message"),
-- bottom, color, and with nothing typed another button (idle = { id, label }).
-- Pressed is "send", Enter is "submit:<id>". Returns the last row left free.
function Scene:composer(field, options)
    options = options or {}
    local target = self.target
    local width, height = target.getSize()
    local bottom = options.bottom or height - 1
    local color = options.color or ui.theme.accent
    local floor = self:field(options.id or "message", field, 2, bottom, width - 6,
        options.lines or 5, true) - 1
    local typed = util.trim(field.value) ~= ""
    local idle = not typed and options.idle or nil
    self:button(idle and idle[1] or "send", width - 3, bottom - 1, 3, 3,
        idle and idle[2] or "\16", { slim = true, background = typed and color or ui.theme.panel,
            foreground = typed and ui.inkOn(color) or idle and color or ui.theme.muted })
    if field.maxLength >= 60 and #field.value >= field.maxLength - 20 then
        local left = tostring(field.maxLength - #field.value)
        ui.text(target, width - #left, floor, left, ui.theme.warning)
    end
    return floor
end

-- A page to write on: the whole of a long text, `height` rows of it, with the
-- lines Enter makes (field.breaks). It scrolls with the wheel, and comes back
-- to the cursor when somebody types.
function Scene:editor(id, field, x, top, width, height)
    field.breaks = true
    field.scroll = field.scroll or { offset = 0 }
    if not field.focused then field.top = field.scroll.offset + 1 end
    local rows = drawField(self.target, field, x, top, width, height, ui.theme.ink)
    field.scroll.offset = field.top - 1
    self:hotspot("field:" .. id, x, top, width, height)
    self.fields = self.fields or {}
    self.fields[#self.fields + 1] = { id = id, field = field, x = x, y = top, rows = height }
    self.scroller = { state = field.scroll, most = math.max(0, #rows - height),
        page = math.max(1, height - 1), step = 3, field = field }
end

-- The field typing goes to, and what it does with a key or a character.
function Scene:focus()
    for _, entry in ipairs(self.fields or {}) do
        if entry.field.focused then return entry end
    end
    return nil
end

typing.key = fieldKey
function typing.place(entry, x, y)
    local field = entry.field
    local rows = fieldRows(field.value, field.width or 1000)
    local row = rows[math.min(#rows, field.top + math.max(0, y - entry.y))]
    field.cursor = math.max(0, math.min(row.from - 1 + math.max(0, x - entry.x),
        row.to == #field.value and row.to or row.to - 1))
end

-- The on-screen keyboard is for a screen that is touched -- a monitor, where
-- nobody can type. A Pocket and a computer have a real one, so theirs stays
-- away unless it is asked for ("ABC"), and the text gets the room.
local keyboardWanted = false

function ui.input(target, title, options)
    target = surface(target)
    options = options or {}
    local field = ui.field({ value = options.initial, maxLength = options.maxLength,
        mode = options.mode, mask = options.mask, focused = true,
        placeholder = options.placeholder })
    local boardRows = keyboardRows(options.mode)
    -- 11.0: suggestions under the field as you type. `options.suggest(value)`
    -- returns { label = , detail = } items; tapping one returns the text and
    -- the item. Worked out again only when the text changes, not on every
    -- blink of the cursor.
    local suggestions, suggestedFor = {}, nil
    local chosen, short = 1, false
    while true do
        -- FoxyOS 16: a code pasted from a notification, typed for you.
        local pasted = takePaste()
        if pasted then
            field.value, field.cursor = "", 0
            ui.fieldInsert(field, pasted)
        end
        local width, height = target.getSize()
        local board = typing.touched or keyboardWanted
        ui.clear(target)
        ui.header(target, title, options.hint)
        local scene = ui.scene(target)

        -- From the bottom up: the buttons, the keyboard if there is one, and
        -- all the rest is for the text.
        local actionHeight = height >= 18 and 2 or 1
        local actionY = height - actionHeight + 1
        local floor = actionY - 1
        if board then
            local spaceY = options.allowSpace and floor or nil
            local startY = (spaceY or floor + 1) - #boardRows
            for rowIndex, row in ipairs(boardRows) do
                local keyWidth = math.max(1, math.floor((width - 2) / #row))
                local startX = math.floor((width - keyWidth * #row) / 2) + 1
                for index = 1, #row do
                    local key = row:sub(index, index)
                    scene:button("key:" .. key, startX + (index - 1) * keyWidth,
                        startY + rowIndex - 1, keyWidth, 1, key, {
                            background = key == "<" and ui.theme.danger or ui.theme.panelAlt,
                            foreground = key == "<" and colors.white or colors.black,
                        })
                end
            end
            if spaceY then
                scene:button("space", 2, spaceY, width - 2, 1, "Space",
                    { background = ui.theme.panel, foreground = ui.theme.ink })
            end
            floor = startY - 1
        end

        local fieldY = options.hint and 5 or 4
        if fieldY + 2 > floor then fieldY = options.hint and 4 or 3 end
        local textWidth = width - 5
        if options.suggest and field.value ~= suggestedFor then
            suggestedFor, chosen = field.value, 1
            suggestions = #util.trim(field.value) > 0 and (options.suggest(field.value) or {}) or {}
        end
        local spare = floor - fieldY - 2 - (#suggestions > 0 and 3 or 1)
        local rows = math.max(1, ui.fieldHeight(field, textWidth, math.max(1, spare)))
        if fieldY + rows + 1 <= floor then
            ui.box(target, 2, fieldY, width - 2, rows + 2, ui.theme.panel, { slim = true })
        else
            ui.fill(target, 2, fieldY + 1, width - 2, rows, ui.theme.panel)
        end
        drawField(target, field, 3, fieldY + 1, textWidth, rows, ui.theme.ink)
        scene:hotspot("field", 2, fieldY, width - 2, rows + 2)
        scene.fields = { { id = "input", field = field, x = 3, y = fieldY + 1, rows = rows } }
        local under = fieldY + rows + 2

        -- How much room is left, once that is worth knowing; and what Done is
        -- waiting for, rather than Done doing nothing.
        if under <= floor then
            local left = field.maxLength - #field.value
            if short then
                ui.text(target, 3, under, ui.truncate("At least " .. (options.minLength or 1)
                    .. ((options.minLength or 1) == 1 and " letter" or " letters"), width - 4),
                    ui.theme.warning)
            elseif field.maxLength >= 60 or left <= 5 then
                local count = #field.value .. "/" .. field.maxLength
                ui.text(target, width - #count, under, count, left <= 0 and ui.theme.warning
                    or ui.theme.muted)
            end
            for index, item in ipairs(suggestions) do
                local y = under + index - 1
                if y > floor then break end
                local detail = item.detail and tostring(item.detail) or ""
                local shade = index == chosen and ui.theme.accent or ui.theme.panel
                local ink = index == chosen and (ui.theme.accentInk or colors.black) or ui.theme.ink
                ui.fill(target, 2, y, width - 2, 1, shade)
                ui.text(target, 3, y, ui.truncate(tostring(item.label),
                    math.max(1, width - 5 - #detail)), ink)
                if #detail > 0 and #detail < width - 8 then
                    ui.text(target, width - #detail, y, detail, index == chosen and ink
                        or ui.theme.muted)
                end
                scene:hotspot("suggest:" .. index, 2, y, width - 2, 1)
            end
        end

        local third = board and 0 or 5
        local half = math.floor((width - 3 - third) / 2)
        scene:button("cancel", 2, actionY, half, actionHeight, "Cancel",
            { background = ui.theme.panel })
        if not board then
            ui.text(target, 3 + half, actionY, "abc", ui.theme.muted)
            scene:hotspot("keyboard", 3 + half, actionY, 3, 1)
        end
        scene:button("ok", 3 + half + third - (board and 0 or 1), actionY,
            width - 3 - half - third + (board and 1 or 2) - 1, actionHeight, "Done",
            { background = ui.theme.accent, foreground = ui.theme.accentInk
                or ui.inkOn(ui.theme.accent) })

        local action = scene:wait({ tickRate = 0.4, flash = false,
            keys = #suggestions > 0 and type(keys) == "table" and { [keys.up or 0] = "up",
                [keys.down or 0] = "down" } or nil })
        local picked = tonumber(action and action:match("^suggest:(%d+)$"))
        if action ~= "__tick" then field.clock = 0 end
        if action == "__edit" then short = false end
        if picked and suggestions[picked] then
            return field.value, suggestions[picked]
        elseif action == "up" or action == "down" then
            chosen = math.max(1, math.min(#suggestions, chosen + (action == "up" and -1 or 1)))
        elseif action == "__tick" then
            field.clock = field.clock + 1
        elseif action == "cancel" or action == "__terminate" then
            return nil
        elseif action == "keyboard" then
            keyboardWanted = true
        elseif action == "submit:input" and suggestions[chosen] and options.pickOnEnter ~= false
            and chosen > 1 then
            return field.value, suggestions[chosen]
        elseif action == "ok" or action == "submit:input" then
            local trimmed = options.keepSpaces and field.value or util.trim(field.value)
            if #trimmed >= (options.minLength or 1) then return trimmed end
            short = true
        elseif action == "space" then
            ui.fieldInsert(field, " ")
        elseif action == "key:<" then
            ui.fieldBackspace(field)
        else
            local key = action and action:match("^key:(.)$")
            if key then
                -- The keys are drawn in capitals; people write in lower case.
                -- A real keyboard types what it types.
                if options.mode == "email" or options.mode == "text" then key = string.lower(key) end
                ui.fieldInsert(field, key)
            end
        end
    end
end

-- What a page can do, as rows: { id, title, detail, right, mark, ... } each,
-- two high when any of them has a detail. options: top, bottom, state.
function Scene:rows(rows, options)
    local slim = options.slim
    if slim == nil then
        slim = true
        for _, row in ipairs(rows) do if row.detail or row.avatar then slim = false end end
    end
    return self:list({ items = rows, top = options.top or 5, bottom = options.bottom
        or ui.contentBottom(self.target), pitch = slim and 2 or 3, gap = 1, state = options.state,
        draw = function(row, _, y, room)
            local shown = {}
            for key, value in pairs(row) do shown[key] = value end
            shown.slim = slim
            if not shown.avatar and not shown.icon then shown.mark = shown.mark or ui.theme.accent end
            if shown.danger then shown.mark, shown.ink = ui.theme.danger, ui.theme.danger end
            if row.id and not shown.right and shown.on == nil and not shown.danger then
                shown.right = "\16"
            end
            self:row(row.id, 2, y, room - 2, shown)
        end })
end

-- FoxyOS 19: choosing one of a list, on a page of its own. spec: title, hint,
-- items, row(item, index) -> what Scene:row shows for it (or a string), about
-- (words over the list), empty ({ title, body }), more ({ id, label }: a
-- button beside the title), current (the item chosen now), tick and refresh()
-- -> new items. Returns the item and its number, the more button's id, or nil.
function ui.choose(target, spec)
    target = surface(target)
    local state, items = { offset = 0 }, spec.items or {}
    while true do
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, spec.title, spec.hint)
        local scene, top = ui.scene(target), 5
        if spec.more then scene:action(spec.more.id, spec.more.label) end
        if spec.about then
            top = top + ui.wrappedText(target, 2, 5, spec.about, width - 2, 4, ui.theme.muted) + 1
        end
        local rows, slim = {}, true
        for index, item in ipairs(items) do
            local row = spec.row and spec.row(item, index) or item
            if type(row) ~= "table" then row = { title = tostring(row) } end
            if not row.icon and not row.avatar and not row.mark then row.mark = ui.theme.accent end
            if spec.current ~= nil and item == spec.current then
                row.ink, row.right = ui.theme.accent, row.right or "\7"
            end
            if row.detail or row.icon or row.avatar then slim = false end
            rows[index] = row
        end
        scene:list({ items = rows, top = top, bottom = height - 1, pitch = slim and 2 or 3, gap = 1,
            state = state, draw = function(row, index, y, room)
                row.slim = slim
                scene:row("pick:" .. index, 2, y, room - 2, row)
            end })
        if #items == 0 then
            local none = spec.empty or {}
            ui.empty(target, top, height - 1, none.title or "Nothing here yet", none.body)
        end
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait({ tickRate = spec.tick })
        if action == "back" or action == "__terminate" then return nil end
        if spec.more and action == spec.more.id then return action end
        if action == "__tick" and spec.refresh then items = spec.refresh() or items end
        local index = tonumber(action and action:match("^pick:(%d+)$"))
        if index and items[index] ~= nil then return items[index], index end
    end
end

-- A form, FoxyOS 19: everything a screen needs to know, on one page, instead
-- of a text box after a text box. Each of spec.fields is { id, label, kind,
-- ... }: "text" (the default), "number", "integer", "code" -- with value,
-- maxLength, minLength, placeholder, optional, lines -- "choice" with options
-- ({ id, label }) and value, or "switch" with value. A field with
-- `when(values)` shows only while that is true. spec.check(values) may refuse
-- with words. Tab, Enter and the arrows move through it. Returns the values
-- by id, or nil.
function ui.form(target, spec)
    target = surface(target)
    local entries, values = {}, {}
    for _, given in ipairs(spec.fields) do
        local kind = given.kind or "text"
        local entry = { spec = given, kind = kind, id = given.id }
        if kind == "choice" then
            values[given.id] = given.value or (given.options[1] and given.options[1].id)
        elseif kind == "switch" then
            values[given.id] = given.value == true
        else
            entry.field = ui.field({ value = given.value, maxLength = given.maxLength,
                mode = kind ~= "text" and kind or given.mode, placeholder = given.placeholder,
                mask = given.mask and (given.mask == true and "\7" or given.mask) or nil })
        end
        entries[#entries + 1] = entry
    end
    local current, offset, problem = 1, 0, nil
    -- spec.start: the field to begin at, when the ones before it are filled in.
    for index, entry in ipairs(entries) do if entry.id == spec.start then current = index end end
    local function gather()
        for _, entry in ipairs(entries) do
            if entry.field then values[entry.id] = util.trim(entry.field.value) end
        end
        return values
    end
    local function shown()
        local list = {}
        gather()
        for _, entry in ipairs(entries) do
            if not entry.spec.when or entry.spec.when(values) then list[#list + 1] = entry end
        end
        return list
    end
    local function move(list, step)
        current = math.max(1, math.min(#list + 1, current + step))
    end
    local function lacking(list)
        for index, entry in ipairs(list) do
            local least = entry.spec.optional and 0 or entry.spec.minLength or 1
            local value = values[entry.id]
            if entry.field and #value < least and not (entry.spec.optional and value == "") then
                return index, value == "" and (entry.spec.label .. " is needed")
                    or (entry.spec.label .. ": at least " .. least)
            end
        end
        if spec.check then
            local why, id = spec.check(values)
            if why then
                for index, entry in ipairs(list) do if entry.id == id then return index, why end end
                return current, why
            end
        end
        return nil
    end
    while true do
        local width, height = target.getSize()
        local list = shown()
        current = math.max(1, math.min(#list + 1, current))
        for index, entry in ipairs(list) do
            if entry.field then entry.field.focused = index == current end
        end
        ui.clear(target)
        ui.header(target, spec.title, spec.hint)
        local scene = ui.scene(target)
        scene.ownKeyboard = true
        local top, floor = spec.hint and 5 or 4, height - 3
        -- Where each field falls, and how far the page is scrolled to have
        -- the one being filled in on it.
        local room, y, starts, tall = floor - top + 1, 1, {}, {}
        for index, entry in ipairs(list) do
            starts[index] = y
            tall[index] = entry.field and ui.fieldHeight(entry.field, width - 5,
                index == current and (entry.spec.lines or 4) or 1) or 1
            y = y + tall[index] + 2
        end
        local total = y - 2
        local focus = math.min(current, #list)
        if starts[focus] then
            if starts[focus] - 1 < offset then offset = starts[focus] - 1 end
            if starts[focus] + tall[focus] > offset + room then
                offset = starts[focus] + tall[focus] - room
            end
        end
        offset = math.max(0, math.min(offset, math.max(0, total - room)))
        for index, entry in ipairs(list) do
            local at = top + starts[index] - 1 - offset
            local lit = index == current
            if at >= top and at <= floor then
                -- "optional", at the end of the line, when there is room for it.
                local label = entry.spec.label
                ui.text(target, 2, at, ui.truncate(label, width - 2), lit and ui.theme.accent
                    or ui.theme.muted)
                if entry.spec.optional and #label + 12 <= width then
                    ui.text(target, width - 8, at, "optional", ui.theme.muted)
                end
            end
            local boxY = at + 1
            if boxY >= top and boxY + tall[index] - 1 <= floor then
                if entry.field then
                    scene:field(entry.id, entry.field, 2, boxY + tall[index] - 1, width - 2,
                        entry.spec.lines or 4)
                    if lit and entry.field.maxLength >= 60 and at >= top
                        and #entry.field.value > entry.field.maxLength * 0.6 then
                        local count = #entry.field.value .. "/" .. entry.field.maxLength
                        ui.text(target, width - #count - 1, at, " " .. count, ui.theme.muted)
                    end
                elseif entry.kind == "switch" then
                    local on = values[entry.id]
                    ui.box(target, 2, boxY, width - 2, 1, ui.theme.panel)
                    ui.text(target, 3, boxY, on and "On" or "Off", ui.theme.ink)
                    ui.fill(target, width - 5, boxY, 4, 1, on and ui.theme.success or ui.theme.muted)
                    ui.fill(target, on and width - 3 or width - 5, boxY, 2, 1, ui.theme.ink)
                    scene:hotspot("set:" .. index, 2, boxY, width - 2, 1)
                else
                    -- Side by side when they fit; turned with < > when not.
                    local x, fits = 2, -1
                    for _, option in ipairs(entry.spec.options) do fits = fits + #option.label + 3 end
                    if fits <= width - 2 then
                        local spare = math.floor((width - 2 - fits) / #entry.spec.options)
                        for number, option in ipairs(entry.spec.options) do
                            local on = values[entry.id] == option.id
                            local wide = #option.label + 2 + spare
                            scene:button("pick:" .. index .. ":" .. number, x, boxY, wide, 1,
                                option.label, { flash = false, background = on and ui.theme.accent
                                    or ui.theme.panel, foreground = on and (ui.theme.accentInk
                                    or colors.black) or ui.theme.ink })
                            x = x + wide + 1
                        end
                    else
                        local label, swatch = "", nil
                        for _, option in ipairs(entry.spec.options) do
                            if option.id == values[entry.id] then
                                label, swatch = option.label, option.color
                            end
                        end
                        ui.box(target, 2, boxY, width - 2, 1, ui.theme.panel)
                        if swatch then ui.fill(target, 5, boxY, width - 8, 1, swatch) end
                        ui.center(target, boxY, ui.truncate(label, width - 8), swatch
                            and ui.inkOn(swatch) or ui.theme.ink, swatch)
                        scene:button("turn:" .. index .. ":-1", 2, boxY, 3, 1, "\17",
                            { flash = false, background = ui.theme.panel, foreground = ui.theme.accent })
                        scene:button("turn:" .. index .. ":1", width - 3, boxY, 3, 1, "\16",
                            { flash = false, background = ui.theme.panel, foreground = ui.theme.accent })
                    end
                end
            end
        end
        if offset > 0 then ui.text(target, width, top, "\30", ui.theme.accent) end
        if offset + room < total then ui.text(target, width, floor, "\31", ui.theme.accent) end
        if problem then
            ui.fill(target, 1, height - 2, width, 1, ui.theme.background)
            ui.text(target, 2, height - 2, ui.truncate(problem, width - 2), ui.theme.warning)
        end
        local half = math.floor((width - 3) * 0.4)
        scene:button("cancel", 2, height - 1, half, 2, spec.cancel or "Cancel",
            { background = ui.theme.panel })
        scene:button("submit", 3 + half, height - 1, width - 3 - half, 2, spec.submit or "Done",
            { background = current > #list and ui.theme.ink or ui.theme.accent,
                foreground = colors.black })
        local action = scene:wait({ tickRate = 0.4, scroll = true, flash = false,
            keys = type(keys) == "table" and { [keys.tab or 0] = "__next", [keys.enter or 0] = "enter",
                [keys.up or 0] = "__previous", [keys.down or 0] = "__next" } or nil })
        local entry = list[current]
        if entry and entry.field then
            entry.field.clock = action == "__tick" and entry.field.clock + 1 or 0
        end
        if action ~= "__tick" and action ~= "submit" and action ~= "enter"
            and not (action or ""):match("^submit:") then problem = nil end
        local tapped = action and action:match("^field:(.+)$")
        local pickIndex, pickNumber = (action or ""):match("^pick:(%d+):(%d+)$")
        local turnIndex, turnStep = (action or ""):match("^turn:(%d+):(%-?%d+)$")
        local flipped = tonumber((action or ""):match("^set:(%d+)$"))
        if action == "cancel" or action == "__terminate" then
            return nil
        elseif tapped then
            for index, item in ipairs(list) do if item.id == tapped then current = index end end
            local item = list[current]
            -- On a monitor there is nothing to type on but the screen itself.
            if typing.touched and item and item.field then
                local kind = item.kind ~= "text" and item.kind or item.spec.mode
                local typed = ui.input(target, item.spec.label, { initial = item.field.value,
                    maxLength = item.field.maxLength, allowSpace = true, minLength = 0,
                    mode = kind, mask = item.spec.mask, hint = item.spec.placeholder })
                if typed then
                    item.field.value, item.field.cursor = typed, #typed
                    move(list, 1)
                end
            end
        elseif pickIndex then
            current = tonumber(pickIndex)
            values[list[current].id] = list[current].spec.options[tonumber(pickNumber)].id
        elseif turnIndex then
            current = tonumber(turnIndex)
            local options, at = list[current].spec.options, 1
            for number, option in ipairs(options) do
                if option.id == values[list[current].id] then at = number end
            end
            values[list[current].id] = options[(at - 1 + tonumber(turnStep)) % #options + 1].id
        elseif flipped then
            current = flipped
            values[list[flipped].id] = not values[list[flipped].id]
        elseif action == "__next" or action == "__scrolldown" then
            move(list, 1)
        elseif action == "__previous" or action == "__scrollup" then
            move(list, -1)
        elseif (action == "enter" or (action or ""):match("^submit:")) and current < #list then
            move(list, 1)
        elseif action == "submit" or action == "enter" or (action or ""):match("^submit:") then
            local index, why = lacking(list)
            if not index then return gather() end
            current, problem = index, why
        end
    end
end

-- `first`, FoxyOS 19: a digit already typed, on the screen this was opened from.
function ui.pin(target, title, allowCancel, first)
    target = surface(target)
    local value = tostring(first or ""):match("^%d$") or ""
    local layout = {
        { "1", "2", "3" }, { "4", "5", "6" }, { "7", "8", "9" },
        { "C", "0", "<" },
    }
    while true do
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, title or "Enter PIN", "Four digits")
        local scene = ui.scene(target)
        local bottom = allowCancel and not phoneStyle and height - 1 or height
        -- Keys as big as the screen has room for.
        local keyWidth = math.max(5, math.min(9, math.floor((width - 4) / 3)))
        local startX = math.floor((width - keyWidth * 3 - 2) / 2) + 1
        local tall = bottom - 6 >= 11 and 2 or 1
        local step = tall == 2 and 3 or bottom - 6 >= 7 and 2 or 1
        local startY = math.max(tall == 2 and 7 or 5, bottom - (step * 3 + tall) + 1 - (tall == 2
            and 1 or 0))
        -- Four places, filled as they are typed.
        local dotsY = math.max(4, math.floor((3 + startY) / 2))
        local dotsX = math.floor((width - 11) / 2) + 1
        for place = 1, 4 do
            local x = dotsX + (place - 1) * 3
            ui.fill(target, x, dotsY, 2, 1, place <= #value and ui.theme.accent or ui.theme.panel)
        end
        for row = 1, 4 do
            for column = 1, 3 do
                local label = layout[row][column]
                local digit = label:match("%d")
                scene:button("pin:" .. label, startX + (column - 1) * (keyWidth + 1),
                    startY + (row - 1) * step, keyWidth, tall,
                    label == "<" and "\27" or label, { flash = false,
                        background = digit and ui.theme.panel or ui.theme.background,
                        foreground = digit and ui.theme.ink or ui.theme.muted })
            end
        end
        if allowCancel then
            if not (phoneStyle and backMark(scene, "cancel")) then
                scene:button("cancel", 2, height, math.min(8, width - 2), 1, "Back",
                    { background = ui.theme.panel })
            end
        end
        local action = scene:wait({
            keys = keyBindings({
                backspace = "pin:<",
                escape = "cancel",
            }),
            onChar = function(character)
                if character:match("%d") then return "pin:" .. character end
            end,
            flash = false,
        })
        if action == "cancel" or action == "__terminate" then return nil end
        local key = action and action:match("^pin:(.)$")
        if key == "C" then
            value = ""
        elseif key == "<" then
            value = value:sub(1, -2)
        elseif key and key:match("%d") and #value < 4 then
            value = value .. key
            if #value == 4 then
                sleep(0.08)
                return value
            end
        end
    end
end

-- Words on a button that take something away: it is red.
local HARMS = { "delete", "remove", "leave", "refuse", "block", "sign out", "unlink", "off air",
    "erase", "close", "end", "quit", "forget" }
local function harmful(label)
    label = string.lower(tostring(label or ""))
    for _, word in ipairs(HARMS) do
        if label == word or label:sub(1, #word + 1) == word .. " " then return true end
    end
    return false
end

function ui.confirm(target, title, body, yesLabel, noLabel)
    target = surface(target)
    local width, height = target.getSize()
    ui.clear(target)
    ui.header(target, title)
    -- Every confirmation wraps now. Kiosks used to truncate the description to
    -- a single line, hiding what the customer was actually approving.
    local floor, top = height - 4, 5
    local lines = ui.wrap(body or "", math.max(4, width - 6))
    local most = math.max(1, floor - top - 1)
    if #lines > most then
        lines = ui.wrap(body or "", math.max(4, width - 4))
        while #lines > most do table.remove(lines) end
        if #ui.wrap(body or "", math.max(4, width - 4)) > most then
            lines[most] = ui.truncate(lines[most] .. "..", width - 4)
        end
    end
    local bad = harmful(yesLabel)
    if #lines + 2 <= floor - top + 1 then
        ui.card(target, 2, top, width - 2, #lines + 2, bad and ui.theme.danger or ui.theme.accent)
        for index, line in ipairs(lines) do ui.text(target, 4, top + index, line, ui.theme.ink) end
    else
        for index, line in ipairs(lines) do ui.text(target, 3, top + index - 1, line, ui.theme.ink) end
    end
    local scene = ui.scene(target)
    local half = math.floor((width - 3) / 2)
    scene:button("no", 2, height - 2, half, 2, noLabel or "No", { background = ui.theme.panel })
    scene:button("yes", 3 + half, height - 2, width - 3 - half, 2, yesLabel or "Yes",
        { background = bad and ui.theme.danger or ui.theme.accent, foreground = bad
            and colors.white or ui.theme.accentInk or colors.black })
    return scene:wait({ keys = keyBindings({
        y = "yes",
        n = "no",
        escape = "no",
        backspace = "no",
    }) }) == "yes"
end

function ui.networkError(target, err)
    ui.message(target, "error", "Connection failed", err or "Try again", 1.1)
end

return ui
