--!nonstrict
return function(Base)
    local m=Base.new("AutoSell")
    function m:Plan()
        local c=self.Context
        return c.salePlanner.plan(c.state.data.inventory,c.config.data.sell.selected,c.config.data.favorites,c.config.data.sell.protectRarity,c.state.data.rarityOrder)
    end
    function m:Start()
        local c=self.Context
        assert(c.actions:Has("sell"),"Official sell action unavailable")
        assert(#c.config.data.sell.selected>0,"Select items first")
        assert(table.find(c.state.data.rarityOrder,c.config.data.sell.protectRarity),"Official rarity order required")
        local function policy()
            local s=c.config.data.sell
            return s.protectRarity.."|"..table.concat(s.selected,"|").."#"..table.concat(c.config.data.favorites,"|").."#"..table.concat(c.state.data.rarityOrder,"|")
        end
        local authorizedPolicy=policy()
        self.lastSignature=nil
        local function review()
            if not self.Enabled then return end
            if policy()~=authorizedPolicy then
                c.manager:Stop(self.Name)
                c.notify:Show("Sale policy changed; auto sell stopped","warning")
                return
            end
            local plan=self:Plan()
            local signature=c.salePlanner.signature(plan)
            if signature=="" then self.lastSignature=nil; return end
            if signature==self.lastSignature then return end
            self.lastSignature=signature
            local ok,err=c.actions:Run("sell",{items=plan},function(passed)
                c.notify:Show(passed and "Sale completed" or "Sale failed; review inventory","warning")
            end)
            if not ok then c.notify:Show(err,"warning") end
        end
        -- Process only a fresh inventory observation after the user confirms.
        self.Scope:Add(c.bus:On("state",function(key) if key=="inventory" then review() end end))
    end
    return m
end
