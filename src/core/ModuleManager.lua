--!strict
local Manager = {}
Manager.__index = Manager
function Manager.new(scopeFactory: any, logger: any): any
    return setmetatable({ modules = {}, order = {}, scopeFactory = scopeFactory, logger = logger }, Manager)
end
function Manager:Register(module: any, context: any)
    assert(not self.modules[module.Name], "Duplicate module")
    self.modules[module.Name] = module
    table.insert(self.order, module.Name)
    module.Enabled = false
    local ok, err = pcall(function() module:Init(context) end)
    if not ok then self.logger:Write("ERROR", module.Name, "Initialization failed: " .. tostring(err)) end
end
function Manager:Start(name: string): boolean
    local m = self.modules[name]
    if not m or m.Enabled then return false end
    m.Scope = self.scopeFactory.new()
    m.Enabled = true
    local ok, err = pcall(function() m:Start() end)
    if not ok then
        m.Enabled = false
        m.Scope:Clean()
        self.logger:Write("ERROR", name, "Start failed: " .. tostring(err))
        return false
    end
    if not m.Enabled then return false end
    self.logger:Write("SUCCESS", name, "Module started")
    self.logger.bus:Emit("module",name,true)
    return true
end
function Manager:Stop(name: string): boolean
    local m = self.modules[name]
    if not m or not m.Enabled then return false end
    m.Enabled = false
    local ok, err = pcall(function() m:Stop() end)
    if m.Scope then m.Scope:Clean(); m.Scope = nil end
    if not ok then self.logger:Write("ERROR", name, "Stop failed: " .. tostring(err)) end
    self.logger:Write("INFO", name, "Module stopped")
    self.logger.bus:Emit("module",name,false)
    return true
end
function Manager:StopAll()
    for i = #self.order, 1, -1 do self:Stop(self.order[i]) end
end
function Manager:Count(): number
    local n = 0
    for _, m in pairs(self.modules) do if m.Enabled then n += 1 end end
    return n
end
function Manager:Destroy()
    self:StopAll()
    for _, name in ipairs(self.order) do
        local ok = pcall(function() self.modules[name]:Destroy() end)
        if not ok then self.logger:Write("ERROR", name, "Destroy failed") end
    end
end
return Manager
