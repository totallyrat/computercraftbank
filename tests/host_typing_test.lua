-- FoxyOS 19: what is being typed is always on the screen, however long it
-- gets, in the box at the bottom of a chat -- with Send beside it.
local pipe = assert(io.popen("lua5.3 ../tools/preview/pocket.lua ../tools/preview/typing.lua"
    .. " /dev/null 26 20 2>&1"))
local said = pipe:read("a")
pipe:close()
assert(said:find("typing: OK", 1, true), said:sub(1, 2000))
print("host_typing_test: OK")
