--!nonstrict
local Notify = {}
Notify.__index = Notify
function Notify.new(config,bus)
    return setmetatable({config=config,bus=bus},Notify)
end
function Notify:Show(message,level)
    if self.config.data.notifications.enabled then self.bus:Emit("toast",message,level or "info") end
end
return Notify
