--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Fish Filter","Search observed catches and manage your favorites.")
    local f=k:Section("Filter settings")
    k:Text(f,"Name contains"); k:Input(f,"Fish name","filter.name")
    if #c.state.data.rarityOrder>0 then
        local values={"Any"}
        for _,rarity in ipairs(c.state.data.rarityOrder) do table.insert(values,rarity) end
        k:Select(f,"Rarity",values,c.config.data.filter.rarity~="" and c.config.data.filter.rarity or "Any",function(v)
            c.config:Set("filter.rarity",v=="Any" and "" or v)
        end)
    else k:Text(f,"Rarity"); k:Input(f,"Any rarity","filter.rarity") end
    k:Text(f,"Mutation"); k:Input(f,"Any mutation","filter.mutation")
    k:Text(f,"Collection"); k:Input(f,"Any collection","filter.collection")
    k:Slider(f,"Minimum size","filter.minSize",0,1000,1)
    k:Toggle(f,"Favorites only","filter.favoritesOnly")
    local history=k:Section("Catch history")
    k:ListRecords(history,function()
        local out={}
        for _,e in ipairs(c.state.data.catches) do
            if c.library:Matches(e) then table.insert(out,os.date("%H:%M:%S",e.time) .. "  ·  " .. e.name .. "  /  " .. e.rarity .. "  /  " .. e.mutation .. "  /  " .. tostring(e.size or "—")) end
            if #out>=30 then break end
        end
        return out
    end,"No matching observed catches.")
    k:Bind(history,function()
        local min,max=nil,nil
        for _,e in ipairs(c.state.data.catches) do
            if e.size then min=math.min(min or e.size,e.size); max=math.max(max or e.size,e.size) end
        end
        return "Size range  ·  " .. tostring(min or "—") .. " / " .. tostring(max or "—")
    end)
    local fav=k:Section("Favorites")
    local box=k.ui:Input(fav,"Fish name","",function() end)
    local row=k:Row(fav)
    k:Button(row,"Add favorite",function()
        if c.library:AddFavorite(box.Text) then c.notify:Show("Favorite added","success") end
    end,true)
    k:Button(row,"Remove",function() c.library:RemoveFavorite(box.Text) end)
    k:Button(row,"Sort A–Z",function() table.sort(c.config.data.favorites) end)
    k:Bind(fav,function() return table.concat(c.config.data.favorites,", ") ~= "" and table.concat(c.config.data.favorites,", ") or "No favorites saved." end)
    local collection=k:Section("Collection tracker")
    local query=""
    k.ui:Input(collection,"Search collection","",function(v) query=string.lower(v) end)
    k:Bind(collection,function()
        local total,seen=0,0
        for _,fish in ipairs(c.state.data.fishCatalog) do
            total+=1
            if c.state.data.collectionSeen[string.lower(fish.name)] then seen+=1 end
        end
        return total>0 and ("Observed collection  ·  "..seen.." / "..total) or "No authorized fish catalog available."
    end)
    k:ListRecords(collection,function()
        local out={}
        for _,fish in ipairs(c.state.data.fishCatalog) do
            local key=string.lower(fish.name)
            if string.find(key,query,1,true) then
                local range=c.state.data.sizeRanges[key]
                table.insert(out,fish.name.."  ·  "..(c.state.data.collectionSeen[key] and "Seen" or "Unseen")..
                    (range and ("  ·  Size "..range.min.."–"..range.max) or ""))
            end
            if #out>=50 then break end
        end
        return out
    end,"No matching catalog entries.")
end
