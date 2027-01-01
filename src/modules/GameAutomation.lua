--!nonstrict
return function(Base)
    local m=Base.new("GameAutomation")
    function m:Start()
        local c=self.Context
        local cfg=table.clone(c.config.data.automation)
        assert(cfg.spawnTotem or cfg.claimChest or cfg.lochNess,"Select an automation first")
        assert(not cfg.spawnTotem or c.actions:Has("spawnTotem"),"Totem action unavailable")
        assert(not cfg.claimChest or c.actions:Has("claimPirateChest"),"Chest action unavailable")
        assert(not cfg.lochNess or c.actions:Has("lochNess"),"Loch Ness action unavailable")
        local function unchanged()
            for key,value in pairs(cfg) do if c.config.data.automation[key]~=value then return false end end
            return true
        end
        self.Scope:Add(c.bus:On("config",function()
            if not unchanged() then
                c.manager:Stop(self.Name)
                c.notify:Show("Automation settings changed; restart to authorize","warning")
            end
        end))
        local function run(action,payload)
            local ok,err=c.actions:Run(action,payload)
            if not ok then c.notify:Show(err,"warning") end
        end
        self.Scope:Add(c.bus:On("event",function(e)
            if not e.active then return end
            if e.category=="pirateChest" and cfg.claimChest then run("claimPirateChest",{name=e.name}) end
            if e.category=="lochNess" and cfg.lochNess then run("lochNess",{name=e.name}) end
        end))
        local alive=true
        self.Scope:Add(function() alive=false end)
        local worker=task.spawn(function()
            while alive do
                task.wait(cfg.totemInterval)
                if alive and cfg.spawnTotem then run("spawnTotem",{}) end
            end
        end)
        self.Scope:Add(function() if worker and worker~=coroutine.running() then task.cancel(worker) end end)
    end
    return m
end
