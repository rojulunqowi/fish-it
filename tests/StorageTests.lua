--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local logger=load("core/Logger").new(bus)
    local http=game:GetService("HttpService")
    local config=load("services/ConfigService").new(http,load("data/DefaultConfig"),bus)
    local file=nil
    local runtime={capabilities={File="Available"},read=function() return file end,write=function(_,raw) file=raw end}
    local storage=load("services/StorageService").new(runtime,config,logger)
    config:Set("ui.scale",1.2)
    config:Set("webhook.url","https://example.com/hook")
    local exported=assert(config:Encode(false))
    local public=http:JSONDecode(exported)
    assert(public.webhook.url=="" and public.webhook.enabled==false)
    assert(storage:Save())
    config:Reset()
    assert(storage:Load())
    assert(config.data.ui.scale==1.2 and config.data.webhook.url=="https://example.com/hook")
    file="{broken"
    assert(not storage:Load())
    assert(config.data.ui.scale==1.2)
    bus:Destroy()
    return true
end
