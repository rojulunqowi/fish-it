--!strict
local Base = {}
Base.__index = Base
function Base.new(name: string): any
    return setmetatable({ Name = name, Enabled = false, Context = nil, Scope = nil }, Base)
end
function Base:Init(context: any) self.Context = context end
function Base:Start() end
function Base:Stop() end
function Base:Destroy() self:Stop(); self.Context = nil end
function Base:GetStatus(): boolean return self.Enabled end
return Base
