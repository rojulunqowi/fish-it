--!nonstrict
return function(Base)
    local m=Base.new("AutoBuy")
    function m:Start()
        local c=self.Context
        local cfg=c.config.data.buy
        assert(c.actions:Has("purchase"),"Official purchase unavailable")
        assert(not c.actions.busy.purchase,"Purchase already running")
        assert(#cfg.selected>0 and cfg.budget>0,"Select items and a session budget")
        local selected=table.clone(cfg.selected)
        local budget=cfg.budget
        local attempted={}
        self.spent=0
        self.pending=false
        self.runId=(self.runId or 0)+1
        local runId=self.runId
        local function unchanged()
            return c.config.data.buy.budget==budget and table.concat(c.config.data.buy.selected,"|")==table.concat(selected,"|")
        end
        local function process()
            if not self.Enabled or self.pending then return end
            if not unchanged() then
                c.manager:Stop(self.Name)
                c.notify:Show("Purchase policy changed; auto buy stopped","warning")
                return
            end
            for _,name in ipairs(selected) do
                if not attempted[name] then
                    for _,item in ipairs(c.state.data.catalog) do
                        local category=string.lower(item.category or "")
                        if item.name==name and item.available==true and item.currency=="Game" and item.price
                            and (string.find(category,"weather",1,true) or string.find(category,"charm",1,true))
                            and self.spent+item.price<=budget then
                            attempted[name]=true
                            self.pending=true
                            local price=item.price
                            local ok,err=c.actions:Run("purchase",{name=name,expectedPrice=price,expectedCurrency="Game"},function(passed)
                                if self.runId~=runId then return end
                                self.pending=false
                                if passed then self.spent+=price end
                                if self.Enabled then process() end
                            end)
                            if not ok then self.pending=false; c.notify:Show(err,"warning") end
                            return
                        end
                    end
                end
            end
        end
        self.Scope:Add(c.bus:On("state",function(key) if key=="catalog" then process() end end))
    end
    return m
end
