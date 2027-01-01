--!nonstrict
local Config = {}
Config.__index = Config
local pages = { Dashboard=true, Fishing=true, ["Fish Filter"]=true, Events=true, Teleport=true, Shop=true, Visual=true, Webhook=true, Settings=true }
local function copy(v)
    if type(v) ~= "table" then return v end
    local r = {}
    for k, x in pairs(v) do r[k] = copy(x) end
    return r
end
local ranges = {
    ["ui.scale"]={0.65,1.4}, ["ui.transparency"]={0,0.5},
    ["notifications.cooldown"]={0,3600}, ["performance.updateInterval"]={1,30},
    ["performance.monitorInterval"]={1,60}, ["fishing.timeout"]={10,3600},
    ["filter.minSize"]={0,1e9}, ["camera.speed"]={1,100},
    ["camera.sensitivity"]={0.05,2}, ["camera.fov"]={40,110},
    ["automation.totemInterval"]={60,3600},
    ["buy.budget"]={0,1e9},
    ["reminders.seconds"]={5,300},
}
function Config.new(http, defaults, bus)
    return setmetatable({ http=http, defaults=defaults, data=copy(defaults), bus=bus }, Config)
end
function Config:Validate(input)
    if type(input) ~= "table" then return nil, "Expected an object" end
    if input.version and input.version ~= "1.1.0" and input.version ~= "1.0.0" and input.version ~= "0.9.0" then return nil, "Unsupported configuration version" end
    local function merge(base, source, prefix)
        local out = copy(base)
        if type(source) ~= "table" then return out end
        for k, v in pairs(base) do
            local candidate = source[k]
            local path = prefix == "" and k or prefix .. "." .. k
            if path == "favorites" or path == "waypoints" or path == "sell.selected" or path == "buy.selected" then
                local list = {}
                if type(candidate) == "table" then
                    for i, item in ipairs(candidate) do
                        if i > 200 then break end
                        if path=="sell.selected" and i>8 then break end
                        if path=="buy.selected" and i>4 then break end
                        if (path == "favorites" or path == "sell.selected" or path=="buy.selected") and type(item) == "string" then table.insert(list, string.sub(item,1,100))
                        elseif path == "waypoints" and type(item) == "table" and type(item.name) == "string" and type(item.x) == "number" and type(item.y) == "number" and type(item.z) == "number" then
                            if math.abs(item.x)<1e7 and math.abs(item.y)<1e7 and math.abs(item.z)<1e7 then
                                table.insert(list,{name=string.sub(item.name,1,80),x=item.x,y=item.y,z=item.z})
                            end
                        end
                    end
                end
                out[k] = list
            elseif type(v) == "table" then out[k] = merge(v, candidate, path)
            elseif type(candidate) == type(v) then
                if type(v) == "number" then
                    local range = ranges[path]
                    if candidate == candidate and math.abs(candidate) < math.huge then
                        out[k] = range and math.clamp(candidate,range[1],range[2]) or candidate
                    end
                elseif type(v) == "string" then out[k] = string.sub(candidate,1,2048)
                else out[k] = candidate end
            end
        end
        return out
    end
    local result = merge(self.defaults,input,"")
    result.version = "1.1.0"
    if not pages[result.ui.defaultPage] then result.ui.defaultPage = "Dashboard" end
    if result.theme ~= "Purple" and result.theme ~= "Blue" then result.theme = "Purple" end
    if result.language ~= "en" and result.language ~= "id" then result.language = "en" end
    if result.webhook.url ~= "" and not string.match(result.webhook.url, "^https://[%w%.%-]+[:%d]*/[^%s]+$") then
        result.webhook.url = ""; result.webhook.enabled = false
    end
    local validKeys = {}
    for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do validKeys[item.Name] = true end
    for k, key in pairs(result.keybinds) do
        if not validKeys[key] then result.keybinds[k] = self.defaults.keybinds[k] end
    end
    return result
end
function Config:Decode(raw)
    if type(raw) ~= "string" or #raw > 100000 then return false, "Invalid configuration size" end
    local ok, value = pcall(self.http.JSONDecode,self.http,raw)
    if not ok then return false, "Invalid JSON" end
    local result, err = self:Validate(value)
    if not result then return false, err end
    self.data = result
    self.bus:Emit("config")
    return true
end
function Config:Encode(includeSecrets)
    local data = copy(self.data)
    if not includeSecrets then data.webhook.url = ""; data.webhook.enabled = false end
    local ok, raw = pcall(self.http.JSONEncode,self.http,data)
    if not ok then return nil, "JSON encoding failed" end
    return raw
end
function Config:Set(path, value)
    local node = self.data
    local parts = string.split(path, ".")
    for i=1,#parts-1 do if type(node[parts[i]]) ~= "table" then return false end; node=node[parts[i]] end
    if node[parts[#parts]] == nil then return false end
    node[parts[#parts]] = value
    local validated = self:Validate(self.data)
    if validated then self.data = validated end
    self.bus:Emit("config")
    return true
end
function Config:Reset() self.data = copy(self.defaults); self.bus:Emit("config") end
return Config
