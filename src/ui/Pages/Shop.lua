--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Shop","Inspect inventory, merchant listings and available catalog data.")
    local function items(key)
        local out={}
        for _,item in ipairs(c.state.data[key]) do
            table.insert(out,item.name .. "  ·  " .. item.category .. "  ·  " ..
                (key=="inventory" and ("Qty " .. tostring(item.quantity or "—")) or ("Price " .. tostring(item.price or "—"))) ..
                (item.available~=nil and (item.available and "  ·  Available" or "  ·  Unavailable") or "") ..
                (item.description~="" and ("  ·  " .. item.description) or ""))
            if #out>=50 then break end
        end
        return out
    end
    local inv=k:Section("Inventory")
    k:ListRecords(inv,function() return items("inventory") end,"No authorized inventory data available.")
    local cat=k:Section("Merchant catalog")
    k:Bind(cat,function()
        local m=c.state.data.merchant
        return m and (m.name .. (m.active and "  ·  Active" or "  ·  Inactive")) or "Merchant status unavailable."
    end)
    k:ListRecords(cat,function() return items("catalog") end,"No authorized catalog or merchant data available.")
    k:Module(cat,"ShopMonitor")
    k:Toggle(cat,"Price alerts","shopAlerts.price")
    k:Toggle(cat,"Availability alerts","shopAlerts.availability")
    local purchase=k:Section("Official purchase")
    local itemName=k.ui:Input(purchase,"Exact catalog item name","",function() end)
    k:Button(k:Row(purchase),"Review purchase",function()
        if not c.actions:Has("purchase") then c.notify:Show("Official purchase unavailable","warning"); return end
        local name=itemName.Text
        local found
        for _,item in ipairs(c.state.data.catalog) do if item.name==name and item.available==true and item.price and item.currency=="Game" then found=item; break end end
        if not found then c.notify:Show("Available game-currency listing required","warning"); return end
        local price=found.price
        c.confirm("Confirm purchase","Purchase "..name.." at the observed price of "..price.."? The game must verify the price.",function()
            local valid=false
            for _,item in ipairs(c.state.data.catalog) do
                if item.name==name and item.available==true and item.price==price and item.currency=="Game" then valid=true; break end
            end
            if not valid then c.notify:Show("Listing changed; review again","warning"); return end
            local ok,err=c.actions:Run("purchase",{name=name,expectedPrice=price,expectedCurrency="Game"},function(passed)
                c.notify:Show(passed and "Purchase completed" or "Purchase failed",passed and "success" or "warning")
            end)
            if not ok then c.notify:Show(err,"warning") end
        end)
    end)
    k:Text(purchase,c.actions:Has("purchase") and "Official purchase available." or "Unsupported · Game-owned purchase action required.")
    local buy=k:Section("Protected weather and charm auto buy")
    local buyName=k.ui:Input(buy,"Exact weather or charm name","",function() end)
    local buyRow=k:Row(buy)
    k:Button(buyRow,"Add item",function()
        c.manager:Stop("AutoBuy")
        local list=c.config.data.buy.selected
        if buyName.Text~="" and #list<4 and not table.find(list,buyName.Text) then table.insert(list,string.sub(buyName.Text,1,100)); c.refresh() end
    end)
    k:Button(buyRow,"Remove item",function()
        c.manager:Stop("AutoBuy")
        local i=table.find(c.config.data.buy.selected,buyName.Text)
        if i then table.remove(c.config.data.buy.selected,i); c.refresh() end
    end)
    k:Bind(buy,function() return "Selected  ·  "..(#c.config.data.buy.selected>0 and table.concat(c.config.data.buy.selected,", ") or "None") end)
    k:Text(buy,"Session budget in game currency")
    local budget=k.ui:Input(buy,"Budget",tostring(c.config.data.buy.budget),function(v)
        local n=tonumber(v)
        if n and n>=0 and n<=1e9 then c.manager:Stop("AutoBuy"); c.config:Set("buy.budget",n) end
    end)
    k:Bind(buy,function() return "Auto buy  ·  "..(c.manager.modules.AutoBuy.Enabled and "Running" or "Stopped")..
        "  /  Spent "..tostring(c.manager.modules.AutoBuy.spent or 0) end)
    local buyControls=k:Row(buy)
    k:Button(buyControls,"Enable auto buy",function()
        local cfg=c.config.data.buy
        if not c.actions:Has("purchase") or #cfg.selected==0 or cfg.budget<=0 then
            c.notify:Show("Purchase provider, items and budget required","warning"); return
        end
        c.confirm("Authorize auto buy","Buy each selected weather/charm item at most once this session: "..
            table.concat(cfg.selected,", ")..". Maximum total game currency: "..cfg.budget..".",function()
            c.manager:Start("AutoBuy"); c.refresh()
        end)
    end,true)
    k:Button(buyControls,"Stop auto buy",function() c.manager:Stop("AutoBuy"); c.refresh() end)
    for _,category in ipairs({"Weather","Charm"}) do
        local panel=k:Section(category .. " catalog")
        k:ListRecords(panel,function()
            local out={}
            for _,item in ipairs(c.state.data.catalog) do
                if string.find(string.lower(item.category),string.lower(category),1,true) then
                    table.insert(out,item.name .. "  ·  Price " .. tostring(item.price or "—") ..
                        (item.available==true and "  ·  Available" or item.available==false and "  ·  Unavailable" or ""))
                end
            end
            return out
        end,"No observed listings.")
    end
    local hist=k:Section("Inventory history")
    k:ListRecords(hist,function()
        local out={}
        for _,e in ipairs(c.state.data.inventoryHistory) do table.insert(out,os.date("%H:%M:%S",e.time) .. "  ·  " .. e.count .. " items observed") end
        return out
    end,"No inventory changes recorded.")
    k:Text(hist,"Inventory observations are recorded locally. Purchases and sales require game-owned actions.")
    local prices=k:Section("Price and availability history")
    k:ListRecords(prices,function()
        local out={}
        for _,e in ipairs(c.state.data.priceHistory) do
            table.insert(out,os.date("%H:%M:%S",e.time).." · "..e.name.." / "..tostring(e.price or "—")..
                (e.available==true and " / Available" or e.available==false and " / Unavailable" or ""))
        end
        return out
    end,"No listing changes recorded.")
    local sell=k:Section("Protected auto sell")
    k:Text(sell,c.actions:Has("sell") and "Official sale action available." or "Unsupported · Game-owned sale action required.")
    local selected=k.ui:Input(sell,"Exact item name","",function() end)
    local buttons=k:Row(sell)
    k:Button(buttons,"Add item",function()
        c.manager:Stop("AutoSell")
        local name=string.sub(selected.Text,1,100)
        if name~="" and #c.config.data.sell.selected<8 and not table.find(c.config.data.sell.selected,name) then
            table.insert(c.config.data.sell.selected,name); c.refresh()
        end
    end)
    k:Button(buttons,"Remove item",function()
        c.manager:Stop("AutoSell")
        local i=table.find(c.config.data.sell.selected,selected.Text)
        if i then table.remove(c.config.data.sell.selected,i); c.refresh() end
    end)
    k:Bind(sell,function() return "Selected  ·  "..(#c.config.data.sell.selected>0 and table.concat(c.config.data.sell.selected,", ") or "None") end)
    if #c.state.data.rarityOrder>0 then
        k:Select(sell,"Protect this rarity and above",c.state.data.rarityOrder,c.config.data.sell.protectRarity,function(v)
            c.manager:Stop("AutoSell"); c.config:Set("sell.protectRarity",v)
        end)
    else k:Text(sell,"Official rarity order required before selling.") end
    k:Bind(sell,function()
        local plan=c.salePlanner.plan(c.state.data.inventory,c.config.data.sell.selected,c.config.data.favorites,c.config.data.sell.protectRarity,c.state.data.rarityOrder)
        local out={}
        for _,item in ipairs(plan) do table.insert(out,item.name.." ×"..item.quantity) end
        return "Eligible now  ·  "..(#out>0 and table.concat(out,", ") or "None")
    end)
    k:Bind(sell,function() return "Auto sell  ·  "..(c.manager.modules.AutoSell.Enabled and "Running" or "Stopped") end)
    local sellRow=k:Row(sell)
    k:Button(sellRow,"Enable auto sell",function()
        if not c.actions:Has("sell") or #c.config.data.sell.selected==0 then c.notify:Show("Sale provider and selected items required","warning"); return end
        local cfg=c.config.data.sell
        if not table.find(c.state.data.rarityOrder,cfg.protectRarity) then c.notify:Show("Select an official rarity threshold first","warning"); return end
        c.confirm("Authorize auto sell","For this session, automatically sell eligible quantities of "..table.concat(cfg.selected,", ")..
            ". Favorites and "..cfg.protectRarity.." or higher are protected. This can sell future inventory without another prompt.",function()
            c.manager:Start("AutoSell"); c.refresh()
        end)
    end,true)
    k:Button(sellRow,"Stop auto sell",function() c.manager:Stop("AutoSell"); c.refresh() end)
    local purchases=k:Section("Purchase history")
    k:ListRecords(purchases,function()
        local out={}
        for _,e in ipairs(c.state.data.purchases) do
            table.insert(out,os.date("%H:%M:%S",e.time).."  ·  "..e.name.."  /  "..tostring(e.price or "—"))
        end
        return out
    end,"No purchases observed.")
end
