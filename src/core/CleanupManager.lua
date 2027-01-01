--!strict
local Scope = {}
Scope.__index = Scope
function Scope.new(): any
    return setmetatable({ items = {}, closed = false }, Scope)
end
function Scope:Add(item: any): any
    if self.closed then
        if typeof(item) == "RBXScriptConnection" then item:Disconnect() elseif type(item) == "function" then item() end
    else
        table.insert(self.items, item)
    end
    return item
end
function Scope:Clean()
    if self.closed then return end
    self.closed = true
    for i = #self.items, 1, -1 do
        local item = self.items[i]
        local ok, err = pcall(function()
            if typeof(item) == "RBXScriptConnection" then item:Disconnect()
            elseif type(item) == "function" then item() end
        end)
        if not ok then warn("AZVA cleanup: " .. tostring(err)) end
    end
    table.clear(self.items)
end
return Scope
