--!nonstrict
return function(Base)
    local m = Base.new("FishingMonitor")
    function m:Start()
        local c = self.Context
        self.startedAt = os.clock()
        self.stoppedAt=nil
        self.catchCount=0
        self.activityCount=0
        self.lastChange = os.clock()
        self.history = {}
        local function changed(record)
            self.lastChange = os.clock()
            self.warned = false
            table.insert(self.history,1,record)
            if #self.history > 100 then table.remove(self.history) end
        end
        self.Scope:Add(c.bus:On("activity",function(record) self.activityCount+=1; changed(record) end))
        self.Scope:Add(c.bus:On("catch",function(record) self.catchCount+=1; changed(record) end))
        local alive = true
        self.Scope:Add(function() alive = false end)
        local worker=task.spawn(function()
            while alive do
                task.wait(c.config.data.performance.monitorInterval)
                if not alive then break end
                if c.state.data.activity ~= "Unknown" and os.clock()-self.lastChange >= c.config.data.fishing.timeout and not self.warned then
                    self.warned = true
                    c.logger:Write("WARNING",self.Name,"Observed activity has not changed")
                    if c.config.data.fishing.notify then c.notify:Show("Fishing activity is unchanged","warning") end
                    if c.config.data.fishing.autoStop then c.manager:Stop(self.Name) end
                end
            end
        end)
        self.Scope:Add(function()
            if worker and worker~=coroutine.running() then task.cancel(worker) end
        end)
    end
    function m:Stop() self.warned = false; self.stoppedAt=os.clock() end
    function m:Elapsed() return self.startedAt and math.floor((self.stoppedAt or os.clock())-self.startedAt) or 0 end
    return m
end
