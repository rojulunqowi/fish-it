--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local logger=load("core/Logger").new(bus)
    local manager=load("core/ModuleManager").new(load("core/CleanupManager"),logger)
    local m=load("core/ModuleBase").new("Test")
    local count=0
    function m:Start() self.Scope:Add(function() count+=1 end) end
    manager:Register(m,{})
    assert(manager:Start("Test")); assert(not manager:Start("Test"))
    assert(manager:Count()==1)
    manager:StopAll(); assert(not m.Enabled and count==1)
    assert(manager:Start("Test")); manager:Destroy(); assert(count==2)
    bus:Destroy()
    return true
end
