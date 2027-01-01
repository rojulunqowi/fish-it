--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local log=load("core/Logger").new(bus)
    local actions=load("services/ActionService").new(bus,log)
    local provider=Instance.new("BindableFunction")
    local parent=Instance.new("Folder")
    provider.Parent=parent
    assert(not actions:Has("sell"))
    assert(not actions:Register({unknown=provider}))
    assert(actions:Register({sell=provider}))
    assert(actions:Has("sell"))
    assert(not actions:Run("teleport",{}))
    assert(actions:Register({}))
    assert(not actions:Has("sell"))
    actions:Destroy(); assert(not actions:Register({sell=provider}))
    parent:Destroy(); bus:Destroy()
    return true
end
