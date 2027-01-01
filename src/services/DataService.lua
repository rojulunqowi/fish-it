--!nonstrict
local Data = {}
Data.__index = Data
local function cleanText(v, fallback)
    return type(v) == "string" and string.sub(v,1,100) or fallback
end
local function finite(v) return type(v) == "number" and v == v and math.abs(v) < 1e12 end
function Data.new(state, bus, logger)
    return setmetatable({ state=state, bus=bus, logger=logger, catchCount=0, eventCount=0 },Data)
end
-- Call only from an authorized game integration. No remote discovery is performed.
function Data:Observe(kind, payload)
    if self.paused then return false,"Monitoring paused" end
    if type(payload) ~= "table" then return false, "Expected table" end
    local record = { time = os.time() }
    if kind == "catch" then
        record.name = cleanText(payload.name,nil)
        if not record.name then return false, "Catch name required" end
        record.rarity = cleanText(payload.rarity,"Unknown")
        record.mutation = cleanText(payload.mutation,"None")
        record.size = finite(payload.size) and payload.size >= 0 and payload.size or nil
        record.collection = cleanText(payload.collection,"")
        self.catchCount += 1
        local key=string.lower(record.name)
        self.state.data.collectionSeen[key]=(self.state.data.collectionSeen[key] or 0)+1
        if record.size then
            local range=self.state.data.sizeRanges[key] or {min=record.size,max=record.size}
            range.min=math.min(range.min,record.size); range.max=math.max(range.max,record.size)
            self.state.data.sizeRanges[key]=range
        end
        self.state:Prepend("catches",record)
        self.bus:Emit("catch",record)
    elseif kind == "activity" then
        record.name = cleanText(payload.name,nil)
        if not record.name then return false, "Activity name required" end
        if self.state.data.activity ~= record.name then
            self.state:Change("activity",record.name)
            self.state:Change("activityAt",os.clock())
            self.bus:Emit("activity",record)
        end
    elseif kind == "event" then
        record.name = cleanText(payload.name,nil)
        if not record.name or type(payload.active) ~= "boolean" then return false, "Event name and active required" end
        record.active = payload.active
        record.category = cleanText(payload.category,"special")
        record.endsAt = finite(payload.endsAt) and payload.endsAt or nil
        local active = table.clone(self.state.data.activeEvents)
        local changed = (active[record.name] ~= nil) ~= record.active
        if record.active then active[record.name] = record else active[record.name] = nil end
        self.state:Change("activeEvents",active)
        if changed then
            if record.active then self.eventCount += 1 end
            self.state:Prepend("events",record)
            self.bus:Emit("event",record)
        end
    elseif kind == "purchase" then
        record.name=cleanText(payload.name,nil)
        if not record.name then return false,"Purchase name required" end
        record.price=finite(payload.price) and math.max(0,payload.price) or nil
        self.state:Prepend("purchases",record,100)
    elseif kind == "merchant" then
        record.name=cleanText(payload.name,nil)
        if not record.name or type(payload.active)~="boolean" then return false,"Merchant name and active required" end
        record.active=payload.active
        self.state:Change("merchant",record)
    elseif kind == "rarityOrder" then
        local list,seen={},{}
        for i,name in ipairs(payload) do
            if i>30 then break end
            if type(name)~="string" or name=="" then return false,"Invalid rarity order" end
            name=string.sub(name,1,100)
            if seen[name] then return false,"Invalid rarity order" end
            seen[name]=true
            table.insert(list,name)
        end
        if table.concat(list,"|")~=table.concat(self.state.data.rarityOrder,"|") then self.state:Change("rarityOrder",list) end
    elseif kind == "locations" then
        local list={}
        for i,item in ipairs(payload) do
            if i>200 then break end
            if type(item)=="table" and type(item.name)=="string" and finite(item.x) and finite(item.y) and finite(item.z)
                and math.abs(item.x)<1e7 and math.abs(item.y)<1e7 and math.abs(item.z)<1e7 then
                table.insert(list,{name=cleanText(item.name,"Location"),x=item.x,y=item.y,z=item.z})
            end
        end
        self.state:Change("locations",list)
    elseif kind == "inventory" or kind == "catalog" or kind == "fishCatalog" then
        local list = {}
        for i, item in ipairs(payload) do
            if i > 500 then break end
            if type(item) == "table" and type(item.name) == "string" then
                local available = nil
                if type(item.available) == "boolean" then available = item.available end
                table.insert(list,{ name=cleanText(item.name,""), category=cleanText(item.category,"Unknown"),
                    rarity=cleanText(item.rarity,"Unknown"),
                    collection=cleanText(item.collection,""),
                    currency=cleanText(item.currency,"Unknown"),
                    quantity=finite(item.quantity) and math.max(0,item.quantity) or nil,
                    price=finite(item.price) and math.max(0,item.price) or nil,
                    description=cleanText(item.description,""), available=available })
            end
        end
        self.state:Change(kind,list)
        if kind == "inventory" then self.state:Prepend("inventoryHistory",{time=record.time, count=#list},100) end
    else return false, "Unsupported observation" end
    return true
end
return Data
