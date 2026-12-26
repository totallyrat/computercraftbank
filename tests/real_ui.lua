-- The real ui library, for tests whose ui is otherwise a stub.
--
-- Every app draws its tabs with ui.tabBar and many run them with
-- ui.runTabs, so a test that fakes the screen still runs those for real and
-- bounds checks what they draw. lib/ui keeps the lib.util it was loaded
-- with, and a test's own stand-in may be put there later or lack something:
-- it is asked each time, and the real lib/util answers for the rest.
local plain
local util = {}
setmetatable(util, { __index = function(_, name)
    local given = package.loaded["lib.util"]
    if type(given) == "table" and given ~= util and given[name] ~= nil then return given[name] end
    plain = plain or dofile("../lib/util.lua")
    return plain[name]
end })
local saved = package.loaded["lib.util"]
package.loaded["lib.util"] = util
local realUi = dofile("../lib/ui.lua")
package.loaded["lib.util"] = saved
return realUi
