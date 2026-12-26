-- PUMPE Tax Controller (retired in v7.1.0).
--
-- Its duties moved to the Bank Admin Terminal, which holds every tax control
-- this program had plus account approval, balance adjustments, bans, tax
-- demands and system-wide announcements.
--
-- This file is still published because the release manifest's required file
-- list is frozen: Bank Servers older than 7.0.1 reject a manifest that is
-- missing an entry they expect, so removing it would strand them.

local ROOT = fs.getDir(shell.getRunningProgram())
if ROOT == "" then ROOT = "." end
package.path = package.path .. ";" .. fs.combine(ROOT, "?.lua")
    .. ";" .. fs.combine(ROOT, "?/init.lua")

-- Stamped by tools/build_release_manifest.js. A program running beside a
-- config.lua from a different release means a partial install.
local PROGRAM_VERSION = "18.4.1"
local ok, ui = pcall(require, "lib.ui")
local target = term.current()

if ok and type(ui) == "table" then
    ui.callout(target, { big = "Tax", kicker = "Tax Controller", title = "This moved",
        body = "Everything it did is in the Admin Terminal now. Install that with Easy"
            .. " Deployment, using the same code.", yes = { "ok", "OK" } }):wait()
    ui.clear(target)
else
    print("The Tax Controller was retired in v7.1.0.")
    print("Install ADMIN TERMINAL through Easy Deployment instead.")
end
