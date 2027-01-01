-- Minimal client API simulation for wiring tests. This does not render UI.
local nativeTypeof=typeof
local function signal()
    local s={listeners={}}
    function s:Connect(fn)
        local c={Connected=true}
        function c:Disconnect() self.Connected=false end
        table.insert(self.listeners,{fn=fn,c=c})
        return c
    end
    function s:Fire(...)
        for _,l in ipairs(table.clone(self.listeners)) do if l.c.Connected then l.fn(...) end end
    end
    return s
end
local methods={}
local instanceMeta={}
function instanceMeta.__index(obj,key)
    if methods[key] then return methods[key] end
    local p=rawget(obj,"_props")
    if p[key]~=nil then return p[key] end
    if key=="Activated" or key=="MouseEnter" or key=="MouseLeave" or key=="InputBegan" or key=="InputChanged" or key=="FocusLost" then
        p[key]=signal(); return p[key]
    end
    for _,child in ipairs(rawget(obj,"_children")) do if child.Name==key then return child end end
end
function instanceMeta.__newindex(obj,key,value)
    local p=rawget(obj,"_props")
    if key=="Parent" then
        local old=p.Parent
        if old and rawget(old,"_children") then
            local list=rawget(old,"_children")
            for i,v in ipairs(list) do if v==obj then table.remove(list,i); break end end
        end
        if value and rawget(value,"_children") then table.insert(rawget(value,"_children"),obj) end
    end
    p[key]=value
end
local Instance={}
function Instance.new(class)
    return setmetatable({_props={ClassName=class,Name=class,AbsoluteSize={X=100,Y=20},AbsolutePosition={X=0,Y=0}},_children={}},instanceMeta)
end
function methods:FindFirstChild(name)
    for _,child in ipairs(self._children) do if child.Name==name then return child end end
end
function methods:FindFirstChildOfClass(class)
    for _,child in ipairs(self._children) do if child.ClassName==class then return child end end
end
function methods:WaitForChild(name) return assert(self:FindFirstChild(name),name) end
function methods:IsA(class) return self.ClassName==class end
function methods:GetChildren() return table.clone(self._children) end
function methods:GetPropertyChangedSignal() return signal() end
function methods:Destroy()
    for _,child in ipairs(self:GetChildren()) do child:Destroy() end
    self.Parent=nil
end
function methods:CaptureFocus() end
function methods:Play() end
function methods:Invoke(...) return self.OnInvoke(...) end
local function typeof(value)
    if type(value)=="table" and rawget(value,"_props") then return "Instance" end
    if type(value)=="table" and value.Disconnect then return "RBXScriptConnection" end
    return nativeTypeof(value)
end
local function enumNode()
    return setmetatable({}, {__index=function(t,k)
        local v=enumNode()
        rawset(v,"Name",k)
        rawset(t,k,v)
        return v
    end})
end
local Enum=enumNode()
function Enum.KeyCode:GetEnumItems()
    return {{Name="RightShift"},{Name="End"},{Name="F4"},{Name="F8"}}
end
local function xyz(x,y,z) return {X=x,Y=y,Z=z} end
local Vector2={new=xyz,zero=xyz(0,0)}
local Vector3={new=xyz,zero=xyz(0,0,0)}
local function udim(a,b,c,d) return {X={Scale=a,Offset=b},Y={Scale=c,Offset=d}} end
local UDim2={new=udim,fromOffset=function(x,y) return udim(0,x,0,y) end,fromScale=function(x,y) return udim(x,0,y,0) end}
local UDim={new=function(a,b) return {Scale=a,Offset=b} end}
local colorMeta={__index={Lerp=function(self) return self end}}
local Color3={new=function() return setmetatable({},colorMeta) end,fromHex=function() return setmetatable({},colorMeta) end}
local ColorSequence={new=function(...) return {...} end}
local TweenInfo={new=function(...) return {...} end}
local playerGui=Instance.new("PlayerGui")
local player=Instance.new("Player")
playerGui.Parent=player
local services={
    Players={LocalPlayer=player}, HttpService={},
    UserInputService={InputBegan=signal(),InputChanged=signal(),InputEnded=signal()},
    ContextActionService={},
    RunService={Heartbeat=signal(),RenderStepped=signal()},
    TweenService={},TextService={},Stats={},Workspace={},SoundService=Instance.new("SoundService")
}
function services.TweenService:Create() return {Play=function() end} end
function services.ContextActionService:BindActionAtPriority(name) self.bound=name end
function services.ContextActionService:UnbindAction(name) if self.bound==name then self.bound=nil end end
-- Fixture-based JSON stand-in. Studio tests use the real HttpService.
local encoded={}
local serial=0
function services.HttpService:JSONDecode(raw)
    if encoded[raw] then return encoded[raw] end
    if raw=='{"version":"0.9.0","ui":{"scale":999}}' then return {version="0.9.0",ui={scale=999}} end
    if raw=='{"version":"99"}' then return {version="99"} end
    error("Invalid JSON fixture")
end
function services.HttpService:JSONEncode(value)
    serial+=1
    local key="mock-json-"..serial
    encoded[key]=value
    return key
end
function services.UserInputService:GetFocusedTextBox() return nil end
local frame={ToOrientation=function() return 0,0,0 end}
local workspace={CurrentCamera={ViewportSize=xyz(1280,720),CameraType=Enum.CameraType.Custom,CFrame=frame,FieldOfView=70,Parent=true}}
local game={Name="Fish It"}
function game:GetService(name) return assert(services[name],name) end
local task={spawn=function() end,delay=function() end,wait=function() end}
local function warn(...) end
