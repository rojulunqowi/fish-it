--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Webhook","Opt in to delivery of short, non-personal status messages.")
    local s=k:Section("Endpoint")
    local cfg=c.config.data.webhook
    k:Text(s,cfg.url~="" and "Endpoint saved  ·  https://••••••" or "No endpoint configured.")
    local box=k.ui:Input(s,"HTTPS webhook URL","",function() end)
    box.TextTransparency=0
    local row=k:Row(s)
    k:Button(row,"Save endpoint",function()
        local url=box.Text
        if not string.match(url,"^https://[%w%.%-]+[:%d]*/[^%s]+$") then c.notify:Show("Enter a valid HTTPS URL","warning"); return end
        c.config:Set("webhook.url",url); box.Text=""; c.refresh()
    end,true)
    k:Button(row,"Clear",function() c.config:Set("webhook.enabled",false); c.config:Set("webhook.url",""); c.manager:Stop("WebhookManager"); c.refresh() end)
    k.ui:Toggle(s,"Enable webhook delivery",c.config.data.webhook.enabled,c.setWebhook)
    k:Text(s,"HTTP capability  ·  " .. c.runtime.capabilities.HTTP)
    k:Button(k:Row(s),"Send test",function()
        local ok,msg=c.manager.modules.WebhookManager:Test()
        c.notify:Show(msg,ok and "success" or "warning")
    end)
    local types=k:Section("Notification categories")
    for key,title in pairs({session="Session started / ended",event="Event detected",activity="Activity update",error="Error",warning="Runtime warning",config="Configuration updated"}) do
        k:Toggle(types,title,"webhook.categories." .. key)
    end
    k:Text(types,"Messages contain status only. Endpoint credentials are excluded from logs and configuration exports.")
end
