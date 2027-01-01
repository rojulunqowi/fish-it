--!nonstrict
-- Run as a ModuleScript in Studio with the same loader as main.lua.
return function(load)
    local results={}
    for _,name in ipairs({"CoreTests","ModuleTests","ConfigTests","ServiceTests","ValidationTests","StorageTests","SaleTests","ActionTests","AutomationTests"}) do
        local ok,err=pcall(function() assert(load("tests/"..name)(load)) end)
        table.insert(results,{name=name,passed=ok,error=not ok and tostring(err) or nil})
    end
    return results
end
