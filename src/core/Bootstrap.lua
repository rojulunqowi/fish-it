--!nonstrict
local Bootstrap={}
function Bootstrap.start(load)
    local runtime=load("services/RuntimeCapabilities").detect()
    assert(runtime.capabilities.UI=="Available","AZVA requires a local Roblox client with PlayerGui")
    local bus=load("core/EventBus").new()
    local scopeFactory=load("core/CleanupManager")
    local scope=scopeFactory.new()
    local logger=load("core/Logger").new(bus)
    local config=load("services/ConfigService").new(runtime.services.HttpService,load("data/DefaultConfig"),bus)
    local state=load("core/StateManager").new(bus)
    local manager=load("core/ModuleManager").new(scopeFactory,logger)
    local notify=load("services/NotificationService").new(config,bus)
    local storage=load("services/StorageService").new(runtime,config,logger)
    local data=load("services/DataService").new(state,bus,logger)
    local c={runtime=runtime,bus=bus,logger=logger,config=config,state=state,manager=manager,notify=notify,
        storage=storage,data=data,started=os.clock(),gameStatus=load("services/GameDetector").detect()}
    c.library=load("services/LibraryService").new(config)
    c.waypoints=load("services/WaypointService").new(config,runtime,state)
    c.presets=load("data/FishingPresets")
    c.actions=load("services/ActionService").new(bus,logger)
    c.salePlanner=load("services/SalePlanner")
    local Base=load("core/ModuleBase")
    for _,id in ipairs({"FishingMonitor","EventMonitor","PerformanceMonitor","CameraController","WebhookManager","FishingControl","GameAutomation","AutoSell","ShopMonitor","AutoBuy"}) do
        manager:Register(load("modules/"..id)(Base),c)
    end
    storage:Load()
    logger.debug=config.data.performance.debug
    local window
    local monitored
    local destroyed=false
    c.navigate=function(page) if window then window:Navigate(page) end end
    c.refresh=function() if window then window:Refresh() end end
    c.modal=function(...) if window then window:Modal(...) end end
    c.edit=function(...) if window then window:Edit(...) end end
    c.console=function() if window then window:Console() end end
    c.confirm=function(title,message,fn)
        if window then window:Modal(title,message,{{text="Confirm",run=fn,primary=true}}) end
    end
    c.runOfficial=function(name,payload,label)
        if not c.actions:Has(name) then notify:Show("Official action unavailable","warning"); return end
        c.confirm(label,"Confirm this game action?",function()
            local ok,err=c.actions:Run(name,payload,function(passed)
                notify:Show(passed and (label.." completed") or (label.." failed"),passed and "success" or "warning")
            end)
            if not ok then notify:Show(err,"warning") end
        end)
    end
    c.setWebhook=function(enabled)
        if enabled and (runtime.capabilities.HTTP~="Available" or config.data.webhook.url=="") then
            notify:Show("A valid endpoint and HTTP support are required","warning")
            if window then window:Refresh() end
            return false
        end
        config:Set("webhook.enabled",enabled)
        config:Set("notifications.webhookAlerts",enabled)
        if enabled then manager:Start("WebhookManager") else manager:Stop("WebhookManager") end
        if window then window:Refresh() end
        return true
    end
    c.stopAll=function()
        manager:StopAll()
        if window and window.closeModal then window.closeModal(); window.closeModal=nil end
        data.paused=true
        state:Change("activeEvents",{})
        state:Change("activity","Unknown")
        state:Change("activityAt",nil)
        logger:Write("INFO","Hub","All modules stopped")
        notify:Show("All modules stopped","success")
        if window then window:Refresh() end
    end
    c.reload=function()
        if destroyed then return end
        if window then window:Destroy(); window=nil end
        window=load("ui/MainWindow").new(c,load,scopeFactory)
        logger:Write("INFO","UI","Interface loaded")
    end
    c.applyConfig=function()
        local desired=table.clone(config.data.modules)
        local webhook=config.data.webhook.enabled
        manager:StopAll()
        data.paused=false
        for name,key in pairs(monitored) do
            config:Set("modules."..key,desired[key])
            if desired[key] then manager:Start(name) end
        end
        if webhook and config.data.webhook.url~="" and runtime.capabilities.HTTP=="Available" then
            manager:Start("WebhookManager")
        else
            config:Set("webhook.enabled",false)
            config:Set("notifications.webhookAlerts",false)
        end
        c.reload()
    end
    c.destroy=function()
        if destroyed then return end
        destroyed=true
        if manager.modules.WebhookManager.Enabled then
            task.spawn(function() pcall(function() manager.modules.WebhookManager:Session(true) end) end)
        end
        manager:Destroy()
        c.actions:Destroy()
        scope:Clean()
        if window then window:Destroy(); window=nil end
        bus:Destroy()
    end
    scope:Add(bus:On("config",function() logger.debug=config.data.performance.debug end))
    scope:Add(bus:On("actionsChanging",function()
        for _,name in ipairs({"FishingControl","GameAutomation","AutoSell","AutoBuy"}) do manager:Stop(name) end
    end))
    scope:Add(bus:On("actions",function() if window then window:Refresh() end end))
    monitored={FishingMonitor="fishingMonitor",EventMonitor="eventMonitor",PerformanceMonitor="performanceMonitor",ShopMonitor="shopMonitor"}
    scope:Add(bus:On("state",function(key)
        if key=="rarityOrder" then manager:Stop("AutoSell") end
        if key=="rarityOrder" and window and (window.page=="Shop" or window.page=="Fish Filter") then window:Refresh() end
        if key=="locations" and window and window.page=="Teleport" then window:Refresh() end
    end))
    scope:Add(bus:On("module",function(name,enabled)
        local key=monitored[name]
        if key and enabled then data.paused=false end
        if key and config.data.modules[key]~=enabled then config:Set("modules."..key,enabled) end
    end))
    scope:Add(bus:On("log",function(entry)
        if entry.level=="ERROR" and config.data.notifications.errorAlerts then notify:Show("Error in "..entry.source,"error") end
    end))
    local bridge=Instance.new("BindableFunction")
    bridge.Name="AZVA_Fish_It_Bridge"
    bridge.OnInvoke=function(kind,payload)
        if destroyed then return false,"Hub closed" end
        if kind=="registerActions" then return c.actions:Register(payload) end
        return data:Observe(kind,payload)
    end
    bridge.Parent=runtime.player:WaitForChild("PlayerGui")
    scope:Add(function() bridge.OnInvoke=nil; bridge:Destroy() end)
    load("services/InputService").bind(runtime.services.UserInputService,config,scope,{
        toggleUI=function() if window then window:SetVisible(not window.visible) end end,
        emergencyClose=function() c.destroy() end,
        dashboard=function() c.navigate("Dashboard") end,
        stopAll=function() c.stopAll() end,
    })
    c.reload()
    for name,key in pairs(monitored) do
        if config.data.modules[key] then manager:Start(name) end
    end
    if config.data.webhook.enabled and config.data.webhook.url~="" and runtime.capabilities.HTTP=="Available" then
        manager:Start("WebhookManager")
        task.spawn(function() if not destroyed then pcall(function() manager.modules.WebhookManager:Session(false) end) end end)
    elseif config.data.webhook.enabled then
        config:Set("webhook.enabled",false)
        config:Set("notifications.webhookAlerts",false)
        logger:Write("WARNING","Webhook","Delivery unavailable without an endpoint and HTTP support")
    end
    logger:Write("INFO","Hub","Session started")
    local alive=true
    scope:Add(function() alive=false end)
    local ticker=task.spawn(function()
        while alive do
            task.wait(1)
            if alive and window then window:Tick() end
        end
    end)
    scope:Add(function()
        if ticker and ticker~=coroutine.running() then task.cancel(ticker) end
    end)
    local app={}
    function app:Observe(kind,payload)
        if destroyed then return false,"Hub closed" end
        local ok,err=data:Observe(kind,payload)
        if not ok then logger:Write("WARNING","Adapter","Observation rejected") end
        return ok,err
    end
    function app:RegisterActions(providers)
        if destroyed then return false,"Hub closed" end
        return c.actions:Register(providers)
    end
    function app:StopAll() if not destroyed then c.stopAll() end end
    function app:Navigate(page)
        if destroyed then return false end
        for _,name in ipairs(load("ui/Sidebar").pages) do
            if page==name then c.navigate(page); return true end
        end
        return false
    end
    function app:SetVisible(visible) if window then window:SetVisible(visible) end end
    function app:GetDiagnostics()
        return {pageRendered=window and window.lastRenderOK or false,errors=logger.errors,activeModules=manager:Count()}
    end
    function app:Destroy() c.destroy() end
    return app
end
return Bootstrap
