--!nonstrict
return function(Base)
    local m = Base.new("WebhookManager")
    local function send(c, message)
        local cfg = c.config.data.webhook
        if not cfg.enabled then return false, "Webhook disabled" end
        if not string.match(cfg.url,"^https://[%w%.%-]+[:%d]*/[^%s]+$") then return false, "Valid HTTPS URL required" end
        if c.runtime.capabilities.HTTP ~= "Available" then return false, "HTTP unsupported" end
        local body = c.runtime.services.HttpService:JSONEncode({content="AZVA Fish It: " .. message, allowed_mentions={parse={}}})
        local ok, response = pcall(c.runtime.request,{Url=cfg.url,Method="POST",Headers={["Content-Type"]="application/json"},Body=body})
        if not ok or type(response) ~= "table" then return false, "Request failed" end
        local status = response.StatusCode or response.Status
        if type(status) ~= "number" or status < 200 or status >= 300 then return false, "Endpoint rejected request" end
        return true, "Notification sent"
    end
    function m:Test() return send(self.Context,"Test notification") end
    function m:Session(ending)
        local c=self.Context
        if (self.Enabled or ending) and c.config.data.webhook.categories.session then
            return send(c,ending and "Session ended" or "Session started")
        end
        return false,"Session notifications disabled"
    end
    function m:Start()
        local c = self.Context
        self.lastSent={}
        local function queue(category,message)
            if not self.Enabled or not c.config.data.webhook.enabled then return end
            local now=os.clock()
            if now-(self.lastSent[category] or -math.huge)<c.config.data.notifications.cooldown then return end
            self.lastSent[category]=now
            task.spawn(function()
                if self.Enabled then send(c,message) end
            end)
        end
        self.Scope:Add(c.bus:On("event",function(e)
            if c.config.data.webhook.categories.event and e.active then
                queue("event","Event detected")
            end
        end))
        self.Scope:Add(c.bus:On("log",function(entry)
            local categories = c.config.data.webhook.categories
            if (entry.level == "ERROR" and categories.error) or (entry.level == "WARNING" and categories.warning) then
                queue(entry.level,"Runtime " .. string.lower(entry.level))
            end
        end))
        self.Scope:Add(c.bus:On("activity",function()
            if c.config.data.webhook.categories.activity then queue("activity","Activity updated") end
        end))
        self.Scope:Add(c.bus:On("config",function()
            if c.config.data.webhook.categories.config then queue("config","Configuration updated") end
        end))
    end
    return m
end
