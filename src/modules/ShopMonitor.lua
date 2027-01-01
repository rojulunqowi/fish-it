--!nonstrict
return function(Base)
    local m=Base.new("ShopMonitor")
    function m:Start()
        local c=self.Context
        local previous={}
        local function index(list)
            local map={}
            for _,item in ipairs(list) do map[item.name]={price=item.price,available=item.available} end
            return map
        end
        previous=index(c.state.data.catalog)
        self.Scope:Add(c.bus:On("state",function(key,list)
            if key~="catalog" then return end
            local next=index(list)
            for name,item in pairs(next) do
                local old=previous[name]
                if old and (old.price~=item.price or old.available~=item.available) then
                    local change={name=name,time=os.time(),price=item.price,available=item.available}
                    c.state:Prepend("priceHistory",change,100)
                    local prefs=c.config.data.shopAlerts
                    if (prefs.price and old.price~=item.price) or (prefs.availability and old.available~=item.available) then
                        c.notify:Show(name.." listing changed","info")
                    end
                end
            end
            previous=next
        end))
    end
    return m
end
