--!nonstrict
local Modal = {}
function Modal.show(ui,root,title,description,actions)
    local overlay=ui:New("TextButton",{Text="",AutoButtonColor=false,BackgroundColor3=Color3.new(0,0,0),
        BackgroundTransparency=0.35,Size=UDim2.fromScale(1,1),ZIndex=20},root)
    local panel=ui:New("Frame",{BackgroundColor3=ui.t.card,AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(390,0),AutomaticSize=Enum.AutomaticSize.Y,ZIndex=21},overlay)
    ui:Round(panel,14); ui:Border(panel); ui:Pad(panel,18); ui:List(panel,false,10)
    local heading=ui:Label(panel,title,18,nil,true); heading.ZIndex=22
    local detail=ui:Label(panel,description,13,ui.t.muted); detail.TextWrapped=true; detail.AutomaticSize=Enum.AutomaticSize.Y; detail.ZIndex=22
    local function close() if overlay.Parent then overlay:Destroy() end end
    for _,action in ipairs(actions or {}) do
        local b=ui:Button(panel,action.text,function() close(); if action.run then action.run() end end,action.primary)
        b.Size=UDim2.new(1,0,0,34); b.ZIndex=22
    end
    local cancel=ui:Button(panel,"Close",close); cancel.Size=UDim2.new(1,0,0,32); cancel.ZIndex=22
    return close
end
return Modal
