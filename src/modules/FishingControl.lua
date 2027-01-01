--!nonstrict
return function(Base)
    local m=Base.new("FishingControl")
    function m:Start()
        local c=self.Context
        assert(c.actions:Has("startFishing") and c.actions:Has("stopFishing"),"Official fishing controls unavailable")
        local stopProvider=c.actions.providers.stopFishing
        local function stopOfficial()
            task.spawn(function()
                local ok,result=pcall(function() return stopProvider:Invoke({}) end)
                if not ok or result~=true then c.logger:Write("WARNING","FishingControl","Official stop failed") end
            end)
        end
        self.stopOfficial=stopOfficial
        self.requested=true
        local ok,err=c.actions:Run("startFishing",{},function(passed)
            if not passed then
                self.requested=false
                c.manager:Stop(self.Name)
                c.notify:Show("Fishing start failed","warning")
            elseif not self.Enabled then
                stopOfficial()
            end
        end,function(passed) if passed then stopOfficial() end end)
        if not ok then self.requested=false; error(err) end
    end
    function m:Stop()
        if self.requested then
            self.requested=false
            if self.stopOfficial then self.stopOfficial() end
        end
    end
    return m
end
