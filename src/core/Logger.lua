--!strict
local Logger = {}
Logger.__index = Logger
function Logger.new(bus: any): any
    return setmetatable({ entries = {}, errors = 0, bus = bus, debug = false }, Logger)
end
function Logger:Write(level: string, source: string, message: string)
    if level == "DEBUG" and not self.debug then return end
    if level == "ERROR" then self.errors += 1 end
    local entry = { time = os.time(), level = level, source = source, message = message }
    table.insert(self.entries, 1, entry)
    if #self.entries > 150 then table.remove(self.entries) end
    self.bus:Emit("log", entry)
end
function Logger:Clear() table.clear(self.entries) end
return Logger
