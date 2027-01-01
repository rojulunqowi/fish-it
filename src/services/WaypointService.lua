--!nonstrict
local Waypoints={}
Waypoints.__index=Waypoints
function Waypoints.new(config,runtime,state)
    return setmetatable({config=config,runtime=runtime,state=state},Waypoints)
end
function Waypoints:Position()
    local p=self.runtime.player
    local root=p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    return root and root:IsA("BasePart") and root.Position or nil
end
function Waypoints:Add(name)
    local p=self:Position()
    if not p or #self.config.data.waypoints>=200 then return false end
    table.insert(self.config.data.waypoints,{name=string.sub(name~="" and name or "Waypoint",1,80),x=p.X,y=p.Y,z=p.Z})
    table.insert(self.state.data.locationHistory,1,string.format("%.1f, %.1f, %.1f",p.X,p.Y,p.Z))
    if #self.state.data.locationHistory>100 then table.remove(self.state.data.locationHistory) end
    return true
end
function Waypoints:Rename(index,name)
    local w=self.config.data.waypoints[index]
    if not w or name=="" then return false end
    w.name=string.sub(name,1,80)
    return true
end
function Waypoints:Delete(index)
    if not self.config.data.waypoints[index] then return false end
    table.remove(self.config.data.waypoints,index)
    return true
end
return Waypoints
