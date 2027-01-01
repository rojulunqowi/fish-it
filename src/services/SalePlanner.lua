--!nonstrict
local Planner={}
function Planner.plan(inventory,selected,favorites,protectedRarity,order)
    local ranks={}
    for i,name in ipairs(order or {}) do ranks[name]=i end
    local wanted,protected={},{}
    for _,name in ipairs(selected) do wanted[string.lower(name)]=true end
    for _,name in ipairs(favorites) do protected[string.lower(name)]=true end
    local threshold=ranks[protectedRarity]
    if not threshold then return {} end
    local counts={}
    for _,item in ipairs(inventory) do
        local key=string.lower(item.name or "")
        counts[key]=(counts[key] or 0)+1
    end
    local result={}
    for _,item in ipairs(inventory) do
        local key=string.lower(item.name or "")
        local rank=ranks[item.rarity or ""]
        local qty=item.quantity
        -- Unknown rarity and quantities are never eligible.
        if counts[key]==1 and wanted[key] and not protected[key] and rank and rank<threshold and type(qty)=="number" and qty>=1 then
            table.insert(result,{name=item.name,quantity=math.floor(qty),rarity=item.rarity})
        end
    end
    table.sort(result,function(a,b) return a.name<b.name end)
    return result
end
function Planner.signature(plan)
    local parts={}
    for _,item in ipairs(plan) do table.insert(parts,item.name..":"..item.quantity..":"..item.rarity) end
    return table.concat(parts,"|")
end
return Planner
