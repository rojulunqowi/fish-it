--!nonstrict
-- Explicit game-owned local action providers. No remote discovery is performed.
local Actions={}
Actions.__index=Actions
local allowed={startFishing=true,stopFishing=true,spawnTotem=true,claimPirateChest=true,lochNess=true,teleport=true,purchase=true,sell=true}
function Actions.new(bus,logger)
    return setmetatable({bus=bus,logger=logger,providers={},busy={},generation=0,closed=false},Actions)
end
function Actions:Register(providers)
    if self.closed or type(providers)~="table" then return false,"Expected action providers" end
    local nextProviders={}
    for name,provider in pairs(providers) do
        if not allowed[name] or typeof(provider)~="Instance" or not provider:IsA("BindableFunction") then
            return false,"Only supported local BindableFunctions may be registered"
        end
        nextProviders[name]=provider
    end
    self.bus:Emit("actionsChanging")
    self.generation+=1
    self.providers=nextProviders
    self.busy={}
    self.bus:Emit("actions")
    return true
end
function Actions:Has(name)
    local p=self.providers[name]
    return not self.closed and p~=nil and p.Parent~=nil
end
function Actions:Run(name,payload,done,onStale)
    if not self:Has(name) then return false,"Official action unavailable" end
    if self.busy[name] then return false,"Action already running" end
    local generation=self.generation
    local provider=self.providers[name]
    self.busy[name]=true
    task.spawn(function()
        local ok,success=pcall(function() return provider:Invoke(payload) end)
        local passed=ok and success==true
        if self.closed or generation~=self.generation then
            if onStale then onStale(passed) end
            return
        end
        self.busy[name]=nil
        self.logger:Write(passed and "SUCCESS" or "WARNING","Actions",name..(passed and " completed" or " failed"))
        self.bus:Emit("actionResult",name,passed)
        if done then done(passed) end
    end)
    return true
end
function Actions:Destroy()
    self.closed=true; self.generation+=1; self.providers={}; self.busy={}
end
return Actions
