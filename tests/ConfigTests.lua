--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local http=game:GetService("HttpService")
    local config=load("services/ConfigService").new(http,load("data/DefaultConfig"),bus)
    assert(not config:Decode("{broken"))
    assert(config:Decode('{"version":"0.9.0","ui":{"scale":999}}'))
    assert(config.data.version=="1.1.0" and config.data.ui.scale==1.4)
    assert(not config:Decode('{"version":"99"}'))
    local raw=config:Encode(false)
    assert(raw and config:Decode(raw))
    config:Reset(); assert(config.data.ui.scale==1)
    bus:Destroy()
    return true
end
