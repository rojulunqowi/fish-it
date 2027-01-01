--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Fishing","Observe authorized fishing activity and session changes.")
    local s=k:Section("Fishing monitor")
    local controls=k:Section("Official fishing controls")
    k:Bind(controls,function()
        return c.actions:Has("startFishing") and c.actions:Has("stopFishing") and "Official controls available." or "Unsupported · Game-owned fishing controls required."
    end)
    local controlRow=k:Row(controls)
    k:Button(controlRow,"Start fishing",function()
        if not c.actions:Has("startFishing") or not c.actions:Has("stopFishing") then c.notify:Show("Official controls unavailable","warning"); return end
        c.confirm("Start fishing","Start the game's authorized fishing mode for this session?",function()
            c.manager:Start("FishingControl"); c.refresh()
        end)
    end,true)
    k:Button(controlRow,"Stop fishing",function() c.manager:Stop("FishingControl"); c.refresh() end)
    k:Bind(controls,function() return "Control  ·  "..(c.manager.modules.FishingControl.Enabled and "Running" or "Stopped") end)
    k:Module(s,"FishingMonitor")
    k:Bind(s,function()
        local m=c.manager.modules.FishingMonitor
        return "Status  ·  " .. (m.Enabled and "Monitoring" or "Stopped") .. "\nActivity  ·  " .. c.state.data.activity ..
            "\nSession timer  ·  " .. m:Elapsed() .. "s\nCatch events  ·  " .. c.data.catchCount ..
            "\nLast activity  ·  " .. (c.state.data.activityAt and (math.floor(os.clock()-c.state.data.activityAt).."s ago") or "Unavailable")
    end)
    local perf=k:Section("Session performance")
    k:Bind(perf,function()
        local m=c.manager.modules.FishingMonitor
        local elapsed=m:Elapsed()
        return "Observed catches  ·  "..(m.catchCount or 0).."\nActivity changes  ·  "..(m.activityCount or 0)..
            "\nCatches per minute  ·  "..(elapsed>0 and string.format("%.1f",(m.catchCount or 0)*60/elapsed) or "—")
    end)
    local p=k:Section("Monitoring preset")
    local presets=c.presets
    k:Select(p,"Preset",{"Default","Casual","Performance","Custom"},c.config.data.fishing.preset,function(v)
        c.config:Set("fishing.preset",v)
        if presets[v] then
            c.config:Set("fishing.timeout",presets[v].timeout); c.config:Set("performance.monitorInterval",presets[v].interval)
        end
    end)
    k.ui:Slider(p,"Stuck timeout (s)",c.config.data.fishing.timeout,10,300,5,function(v)
        c.config:Set("fishing.timeout",v); c.config:Set("fishing.preset","Custom")
    end)
    k:Slider(p,"Detection interval (s)","performance.monitorInterval",1,30,1)
    k:Toggle(p,"Notify when activity is unchanged","fishing.notify")
    k:Toggle(p,"Stop monitor when stuck","fishing.autoStop")
    local h=k:Section("Activity history")
    k:ListRecords(h,function()
        local out={}
        for i,e in ipairs(c.manager.modules.FishingMonitor.history or {}) do
            if i>15 then break end
            table.insert(out,os.date("%H:%M:%S",e.time) .. "  ·  " .. (e.name or "Activity"))
        end
        return out
    end,"No observed activity yet.")
    k:Text(h,"Instant Fishing Perfect, Stable Result and Blatant Mode · Unsupported. Result manipulation is excluded.")
end
