--!strict
local Detector = {}
function Detector.detect(): string
    local ok, name = pcall(function() return game.Name end)
    if ok and string.lower(name) == "fish it" then return "Fish It (name match)" end
    return "Unverified"
end
return Detector
