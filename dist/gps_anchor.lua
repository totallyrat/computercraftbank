-- PUMPE GPS Anchor.
-- ComputerCraft can only work out where something is by trilaterating four
-- hosts with known coordinates. A network with no constellation cannot locate
-- anything at all, so these anchors are the foundation Proximity Pay stands
-- on: place at least four, spread out, with at least one at a different
-- height, and every other device can then find itself.

local ROOT = fs.getDir(shell.getRunningProgram())
if ROOT == "" then ROOT = "." end
package.path = package.path .. ";" .. fs.combine(ROOT, "?.lua")
    .. ";" .. fs.combine(ROOT, "?/init.lua")

-- Stamped by tools/build_release_manifest.js. A program running beside a
-- config.lua from a different release means a partial install.
local PROGRAM_VERSION = "19.0.0"
local config = require("config")
local util = require("lib.util")
local net = require("lib.net")
local ui = require("lib.ui")

local target = term.current()
local devicePath = fs.combine(ROOT, "gps_anchor.dat")
local device = util.loadTable(devicePath, { x = nil, y = nil, z = nil })
local running = true
local served = 0


local function saveDevice()
    util.saveTable(devicePath, device)
end

-- An anchor is only as good as the coordinates it is told: they come from
-- the network where one is already up, and off F3 otherwise.
local function setupAnchor()
    local fix = net.locate(2) or {}
    local found = fix.x ~= nil
    local fields = {}
    for index, axis in ipairs({ "x", "y", "z" }) do
        fields[index] = { id = axis, label = axis:upper(), kind = "integer",
            maxLength = 8, value = tostring(fix[axis] or device[axis] or "") }
    end
    local values = ui.form(target, { title = "Where is this block?",
        hint = found and "Found by the other anchors" or "Its Targeted Block, on F3",
        submit = "Save", fields = fields })
    if not values then return false end
    device.x, device.y, device.z = tonumber(values.x), tonumber(values.y), tonumber(values.z)
    saveDevice()
    return true
end

local function hostLoop()
    net.gpsHost(device, function() return running end)
end

-- 12.0: Status, Activity and Server tabs, as on every server. An anchor
-- keeps no log, so Activity is how many it has answered.
local function screenLoop()
    ui.serverTabs({
        version = config.version,
        target = target, title = "GPS Anchor", subtitle = "v" .. config.version,
        cards = function()
            return { { "Position", device.x .. ", " .. device.y .. ", " .. device.z,
                ui.theme.success }, { "Answered", served, ui.theme.accent } }
        end,
        lines = function()
            return { { "Four anchors in range, spread apart and not all at", ui.theme.muted },
                { "the same height, let any device locate itself.", ui.theme.muted } }
        end,
        activity = {}, root = ROOT, colorTitle = "Anchor colour", tickRate = 1,
        tick = function()
            net.autoUpdate(config, "anchor", ROOT, nil, { programVersion = PROGRAM_VERSION })
        end,
        actions = {
            { id = "move", label = "Set position", hint = "Read it off F3", run = function()
                if setupAnchor() then
                    ui.message(target, "success", "Position updated", nil, 1)
                end
            end },
            { id = "stop", label = "Shut down", hint = "Stop answering", color = ui.theme.danger,
                run = function() running = false return true end },
        },
        running = function() return running end,
    })
end

-- 12.0: this anchor's main colour, orange unless its owner chose one.
if type(ui.useMainColor) == "function" then ui.useMainColor(ROOT) end
ui.boot(target, "GPS Anchor", (ui.osLabel and ui.osLabel(config) or "FoxyOS"))
net.autoUpdate(config, "anchor", ROOT, nil,
    { force = true, programVersion = PROGRAM_VERSION })

local wireless = false
for _, name in ipairs(peripheral.getNames()) do
    if peripheral.getType(name) == "modem" then
        local modem = peripheral.wrap(name)
        if modem and modem.isWireless and modem.isWireless() then wireless = true end
    end
end
if not wireless then
    ui.callout(target, { big = "GPS", color = ui.theme.warning, kicker = "GPS Anchor",
        title = "No wireless modem", body = "GPS only works over a wireless or an ender modem."
            .. " Put one on this computer and start it again.", yes = { "ok", "OK" } }):wait()
    ui.clear(target)
    return
end

if not device.x and not setupAnchor() then
    ui.clear(target)
    print("GPS Anchor cancelled.")
    return
end

parallel.waitForAny(hostLoop, screenLoop)
ui.clear(target)
print("GPS Anchor stopped.")
