--!nonstrict
local Library={}
Library.__index=Library
function Library.new(config) return setmetatable({config=config},Library) end
function Library:FindFavorite(name)
    for i,v in ipairs(self.config.data.favorites) do if string.lower(v)==string.lower(name) then return i end end
end
function Library:AddFavorite(name)
    name=string.sub(name,1,100)
    if name=="" or self:FindFavorite(name) or #self.config.data.favorites>=200 then return false end
    table.insert(self.config.data.favorites,name)
    return true
end
function Library:RemoveFavorite(name)
    local i=self:FindFavorite(name)
    if not i then return false end
    table.remove(self.config.data.favorites,i)
    return true
end
function Library:Matches(e)
    local cfg=self.config.data.filter
    local function has(a,b) return string.find(string.lower(a or ""),string.lower(b),1,true)~=nil end
    return (not cfg.favoritesOnly or self:FindFavorite(e.name)~=nil)
        and has(e.name,cfg.name) and has(e.rarity,cfg.rarity) and has(e.mutation,cfg.mutation)
        and has(e.collection,cfg.collection) and (e.size or 0)>=cfg.minSize
end
return Library
