--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local seen=0
    local off=bus:On("test",function(v) seen+=v end)
    bus:Emit("test",2); assert(seen==2)
    off(); bus:Emit("test",5); assert(seen==2)
    local scope=load("core/CleanupManager").new()
    local cleaned=0
    scope:Add(function() cleaned+=1 end)
    scope:Clean(); scope:Clean(); assert(cleaned==1)
    local logger=load("core/Logger").new(bus)
    logger:Write("ERROR","Test","Expected test error"); assert(logger.errors==1)
    bus:Destroy()
    return true
end
