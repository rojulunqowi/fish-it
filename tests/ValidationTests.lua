--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local config=load("services/ConfigService").new({},load("data/DefaultConfig"),bus)
    local result=config:Validate({version="0.9.0",ui={scale=999,defaultPage="Missing"},keybinds={toggleUI="InvalidKey"},webhook={url="http://invalid",enabled=true}})
    assert(result.version=="1.1.0" and result.ui.scale==1.4)
    assert(result.ui.defaultPage=="Dashboard" and result.keybinds.toggleUI=="RightShift")
    assert(result.webhook.url=="" and not result.webhook.enabled)
    assert(not config:Validate({version="99"}))
    local old=config:Validate({version="1.0.0",favorites={"Example"}})
    assert(old.version=="1.1.0" and old.favorites[1]=="Example" and old.buy.budget==0)
    bus:Destroy()
    return true
end
