--!strict
local State = {}
State.__index = State
function State.new(bus: any): any
    return setmetatable({ bus = bus, data = { catches = {}, events = {}, activeEvents = {}, inventory = {}, catalog = {}, fishCatalog = {}, rarityOrder = {}, collectionSeen = {}, sizeRanges = {}, locations = {}, priceHistory = {}, locationHistory = {}, activity = "Unknown", activityAt = nil, inventoryHistory = {}, purchases = {} } }, State)
end
function State:Change(key: string, value: any)
    self.data[key] = value
    self.bus:Emit("state", key, value)
end
function State:Prepend(key: string, value: any, limit: number?)
    local list = self.data[key]
    table.insert(list, 1, value)
    if #list > (limit or 200) then table.remove(list) end
    self.bus:Emit("state", key, list)
end
return State
