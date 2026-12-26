-- For host_typing_test.lua: a long message, typed in a chat on the Pocket.
local p = ...
local text = "Meet me at the bakery by the harbour at noon and bring the oak planks for the roof please"
p.open("messages")
for _, id in ipairs(p.buttons()) do
    if tostring(id):find("^chat:") or tostring(id):find("^open:") then p.press(id) break end
end
for index = 1, #text do
    p.type(text:sub(index, index))
    local tail = text:sub(math.max(1, index - 5), index):match("(%S+)%s*$") or ""
    assert(p.has(tail), "after " .. index .. " letters, the last word is off the screen: "
        .. tail .. "\n" .. p.dump())
end
p.press("send")
assert(p.has("roof please") or p.has("please"), "sent, it is in the chat\n" .. p.dump())
print("typing: OK")
