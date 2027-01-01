--!nonstrict
local Sidebar={}
Sidebar.pages={"Dashboard","Fishing","Fish Filter","Events","Teleport","Shop","Visual","Webhook","Settings"}
local symbols={"◈","≈","◇","✦","⌖","▤","◉","↗","⚙"}
function Sidebar.build(ui,parent,collapsed,current,navigate,toggle)
    local width=collapsed and 60 or 172
    local side=ui:New("Frame",{BackgroundColor3=ui.t.sidebar,Size=UDim2.new(0,width,1,0)},parent)
    ui:Pad(side,8); ui:List(side,false,5)
    local brand=ui:Button(side,collapsed and "A" or "AZVA  /  FISH IT",toggle,true)
    brand.Size=UDim2.new(1,0,0,42)
    if not collapsed then
        ui:Label(side,"UTILITY  ·  v1.1.0",10,ui.t.muted,true)
    end
    for i,page in ipairs(Sidebar.pages) do
        local button=ui:Button(side,symbols[i] .. (collapsed and "" or "   " .. ui:Translate(page)),function() navigate(page) end,page==current)
        if collapsed then ui:Tooltip(button,page) end
        button.Size=UDim2.new(1,0,0,35)
    end
    local b=ui:Button(side,collapsed and "»" or "«   Collapse",toggle)
    b.Size=UDim2.new(1,0,0,30)
    return side
end
return Sidebar
