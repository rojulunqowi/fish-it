--!strict
local Bus = {}
Bus.__index = Bus
function Bus.new(): any
    return setmetatable({ listeners = {}, nextId = 0 }, Bus)
end
function Bus:On(topic: string, callback: (...any) -> ()): () -> ()
    self.nextId += 1
    local id = self.nextId
    local list = self.listeners[topic] or {}
    self.listeners[topic] = list
    list[id] = callback
    return function() list[id] = nil end
end
function Bus:Emit(topic: string, ...: any)
    local list = self.listeners[topic]
    if not list then return end
    local snapshot = table.clone(list)
    for id, callback in pairs(snapshot) do
        if list[id] then
            local ok, err = pcall(callback, ...)
            if not ok then warn("AZVA event: " .. tostring(err)) end
        end
    end
end
function Bus:Destroy() table.clear(self.listeners) end
return Bus
