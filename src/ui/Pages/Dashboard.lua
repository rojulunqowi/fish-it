--!nonstrict
return function(k)
    local c=k.c
    local hero=k.ui:New("Frame",{BackgroundColor3=k.ui.t.primary,Size=UDim2.new(1,0,0,88)},k.body)
    k.ui:Round(hero,14); k.ui:Pad(hero,14)
    k.ui:New("UIGradient",{Color=ColorSequence.new(k.ui.t.primary,k.ui.t.bg),Rotation=12},hero)
    k.ui:Label(hero,"AZVA  /  FISH IT",21,k.ui.t.text,true)
    local tag=k.ui:Label(hero,"UTILITY HUB     •     CLIENT SESSION",11,k.ui.t.text,true)
    tag.Position=UDim2.fromOffset(0,32)
    k:Intro("Dashboard","Live session overview  /  AZVA Fish It")
    local overview=k:Section("Session overview")
    local grid=k.ui:New("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,k.narrow and 234 or 150)},overview)
    k.ui:New("UIGridLayout",{CellSize=UDim2.new(k.narrow and 1/2 or 1/3,-6,0,70),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder},grid)
    local cards={
        {"Runtime",function() return c.runtime.capabilities.UI end},
        {"Game",function() return c.gameStatus end},
        {"Session",function() local s=math.floor(os.clock()-c.started); return string.format("%02d:%02d:%02d",s/3600,s/60%60,s%60) end},
        {"Active modules",function() return tostring(c.manager:Count()) end},
        {"Catch events",function() return tostring(c.data.catchCount) end},
        {"Detected events",function() return tostring(c.data.eventCount) end},
    }
    for i,entry in ipairs(cards) do
        local f=k.ui:Card(grid); f.LayoutOrder=i; k.ui:Pad(f,8); k.ui:List(f,false,1)
        k.ui:Label(f,entry[1],11,k.ui.t.muted)
        local l=k.ui:Label(f,entry[2](),15,k.ui.t.text,true); l.TextTruncate=Enum.TextTruncate.AtEnd
        table.insert(k.bindings,function() l.Text=entry[2]() end)
    end
    local quick=k:Section("Quick actions")
    local row=k:Row(quick)
    for _,name in ipairs({"Fishing","Fish Filter","Events","Settings"}) do k:Button(row,name,function() c.navigate(name) end) end
    local row2=k:Row(quick)
    k:Button(row2,"Stop all",function() c.stopAll() end)
    k:Button(row2,"Reload UI",function() c.reload() end)
    local status=k:Section("System status")
    for name,value in pairs(c.runtime.capabilities) do k:Text(status,name .. "  ·  " .. value) end
    k:Bind(status,function() return "Errors  ·  " .. c.logger.errors end)
    local log=k:Section("Recent activity")
    k:ListRecords(log,function()
        local out={}
        for i,e in ipairs(c.logger.entries) do
            if i>12 then break end
            table.insert(out,os.date("%H:%M:%S",e.time) .. "  [" .. e.level .. "]  " .. e.source .. "  ·  " .. e.message)
        end
        return out
    end,"No activity recorded.")
    k:Button(log,"Clear log",function() c.logger:Clear() end)
    k:Button(log,"Open console",function() c.console() end)
end
