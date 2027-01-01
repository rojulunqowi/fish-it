--!nonstrict
return function(Base)
    local m = Base.new("EventMonitor")
    function m:Start()
        local c = self.Context
        self.lastAlert = {}
        local reminded={}
        self.Scope:Add(c.bus:On("event",function(event)
            if not event.active then reminded[event.name]=nil end
            c.logger:Write("INFO",self.Name,event.name .. (event.active and " started" or " ended"))
            local prefs = c.config.data.notifications
            local selected=c.config.data.events[event.category]
            if selected==nil then selected=c.config.data.events.special end
            if event.active and selected and prefs.enabled and prefs.eventAlerts then
                local last = self.lastAlert[event.name] or -math.huge
                if os.clock()-last >= prefs.cooldown then
                    self.lastAlert[event.name] = os.clock()
                    c.notify:Show(event.name .. " detected","success")
                end
            end
        end))
        local alive=true
        self.Scope:Add(function() alive=false end)
        local worker=task.spawn(function()
            while alive do
                task.wait(2)
                if not alive then break end
                local prefs=c.config.data.notifications
                local reminder=c.config.data.reminders
                if reminder.enabled and prefs.enabled and prefs.eventAlerts then
                    for name,event in pairs(c.state.data.activeEvents) do
                        local remaining=event.endsAt and event.endsAt-os.time()
                        local selected=c.config.data.events[event.category]
                        if selected==nil then selected=c.config.data.events.special end
                        if selected and remaining and remaining>0 and remaining<=reminder.seconds and reminded[name]~=event.endsAt then
                            reminded[name]=event.endsAt
                            c.notify:Show(name.." ends in "..math.ceil(remaining).."s","warning")
                        end
                    end
                end
            end
        end)
        self.Scope:Add(function() if worker and worker~=coroutine.running() then task.cancel(worker) end end)
    end
    return m
end
