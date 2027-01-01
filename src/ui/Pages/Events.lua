--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Events","Monitor observed events and configure local reminders.")
    local s=k:Section("Event monitor")
    k:Module(s,"EventMonitor")
    k:Toggle(s,"Event notifications","notifications.eventAlerts")
    k:Slider(s,"Alert cooldown (s)","notifications.cooldown",0,300,5)
    k:Toggle(s,"End-of-event reminders","reminders.enabled")
    k:Slider(s,"Reminder before end (s)","reminders.seconds",5,300,5)
    local prefs=k:Section("Event reminders")
    for key,title in pairs({pirateChest="Pirate Chest",lochNess="Loch Ness",totem="Totem events",weather="Weather events",special="Special events"}) do
        k:Toggle(prefs,title,"events."..key)
    end
    local auto=k:Section("Official event automation")
    local providers={spawnTotem="spawnTotem",claimChest="claimPirateChest",lochNess="lochNess"}
    for key,title in pairs({spawnTotem="Spawn totem",claimChest="Claim pirate chest",lochNess="Loch Ness event"}) do
        k:Toggle(auto,title,"automation."..key)
        k:Text(auto,title.."  ·  "..(c.actions:Has(providers[key]) and "Available" or "Unsupported"))
    end
    k:Slider(auto,"Totem interval (s)","automation.totemInterval",60,3600,30)
    k:Bind(auto,function() return "Automation  ·  "..(c.manager.modules.GameAutomation.Enabled and "Running" or "Stopped") end)
    k:Button(k:Row(auto),"Enable automation",function()
        local cfg=c.config.data.automation
        if not (cfg.spawnTotem or cfg.claimChest or cfg.lochNess) then c.notify:Show("Select an action first","warning"); return end
        for key,action in pairs(providers) do
            if cfg[key] and not c.actions:Has(action) then c.notify:Show("Selected action unavailable","warning"); return end
        end
        c.confirm("Enable automation","Authorize the selected game actions for this session? Totems use the configured interval and may consume game resources. Event actions run when detected.",function()
            c.manager:Start("GameAutomation"); c.refresh()
        end)
    end,true)
    k:Button(k:Row(auto),"Stop automation",function() c.manager:Stop("GameAutomation"); c.refresh() end)
    k:ListRecords(s,function()
        local out={}
        for _,e in pairs(c.state.data.activeEvents) do
            table.insert(out,e.name .. "  ·  Active" .. (e.endsAt and ("  ·  " .. math.max(0,e.endsAt-os.time()) .. "s") or ""))
        end
        return out
    end,"No active events observed.")
    local h=k:Section("Event history")
    k:ListRecords(h,function()
        local out={}
        for i,e in ipairs(c.state.data.events) do
            if i>25 then break end
            table.insert(out,os.date("%H:%M:%S",e.time) .. "  ·  " .. e.name .. (e.active and " started" or " ended"))
        end
        return out
    end,"No events recorded.")
    k:Text(h,"Automation requires explicitly registered game-owned actions.")
end
