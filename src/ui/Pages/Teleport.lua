--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Teleport","Local coordinates and saved navigation waypoints.")
    local s=k:Section("Current position")
    local function position() return c.waypoints:Position() end
    local history=c.state.data.locationHistory
    k:Bind(s,function()
        local p=position()
        return p and string.format("X %.1f   Y %.1f   Z %.1f",p.X,p.Y,p.Z) or "Character position unavailable"
    end)
    local name=k.ui:Input(s,"Waypoint name","",function() end)
    local row=k:Row(s)
    k:Button(row,"Save position",function()
        if not c.waypoints:Add(name.Text) then c.notify:Show("Position unavailable or waypoint limit reached","warning"); return end
        c.refresh()
    end,true)
    local list=k:Section("Saved waypoints")
    for i,w in ipairs(c.config.data.waypoints) do
        local row2=k:Row(list)
        local label=k.ui:Label(row2,string.format("%s  ·  %.1f, %.1f, %.1f",w.name,w.x,w.y,w.z),12)
        label.Size=UDim2.new(1,-150,1,0); label.TextTruncate=Enum.TextTruncate.AtEnd
        k:Button(row2,"Rename",function()
            c.edit("Rename waypoint",w.name,function(v) if c.waypoints:Rename(i,v) then c.refresh() end end)
        end)
        k:Button(row2,"Delete",function()
            c.confirm("Delete waypoint","Remove " .. w.name .. "?",function() c.waypoints:Delete(i); c.refresh() end)
        end)
        k:Button(row2,"Go",function() c.runOfficial("teleport",{name=w.name,x=w.x,y=w.y,z=w.z},"Teleport to "..w.name) end)
    end
    if #c.config.data.waypoints==0 then k:Text(list,"No saved waypoints.") end
    k:Text(list,c.actions:Has("teleport") and "Official teleport available." or "Teleport action · Unsupported. Waypoints provide navigation only.")
    local browser=k:Section("Location browser")
    for _,loc in ipairs(c.state.data.locations) do
        local row3=k:Row(browser)
        k.ui:Label(row3,loc.name,13).Size=UDim2.fromOffset(135,36)
        k:Button(row3,"Save waypoint",function()
            if #c.config.data.waypoints>=200 then c.notify:Show("Waypoint limit reached","warning"); return end
            table.insert(c.config.data.waypoints,{name=loc.name,x=loc.x,y=loc.y,z=loc.z}); c.refresh()
        end)
    end
    if #c.state.data.locations==0 then k:Text(browser,"No authorized locations available.") end
    local h=k:Section("Location history")
    k:ListRecords(h,function() return history end,"No positions saved in this view.")
end
