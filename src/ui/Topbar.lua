--!nonstrict
local Top={}
function Top.build(ui,parent,page,actions,narrow)
    local bar=ui:New("Frame",{BackgroundColor3=ui.t.sidebar,Size=UDim2.new(1,0,0,48)},parent)
    ui:Pad(bar,6)
    local title=ui:Label(bar,page,16,nil,true); title.Position=UDim2.fromOffset(8,0); title.Size=UDim2.new(0.45,0,0,23)
    local status=ui:Label(bar,"●  LOCAL SESSION",9,ui.t.success,true)
    status.Position=UDim2.fromOffset(8,22); status.Size=UDim2.new(0.45,0,0,16)
    local right=ui:New("Frame",{BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(narrow and 140 or 220,32)},bar)
    ui:List(right,true,5)
    for _,item in ipairs({{narrow and "⌕" or "Search",actions.search,narrow and 30 or 65},{"●",actions.notifications,30},{"–",actions.minimize,30},{"×",actions.close,30}}) do
        local b=ui:Button(right,item[1],item[2]); b.Size=UDim2.fromOffset(item[3],30)
    end
    return bar
end
return Top
