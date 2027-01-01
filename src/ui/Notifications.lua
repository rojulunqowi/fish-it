--!nonstrict
local N = {}
function N.attach(ui,root,scope,bus,config)
    local sound=Instance.new("Sound")
    sound.SoundId="rbxasset://sounds/electronicpingshort.wav"
    sound.Volume=0.35
    sound.Parent=game:GetService("SoundService")
    scope:Add(function() sound:Destroy() end)
    local holder=ui:New("Frame",{BackgroundTransparency=1,AnchorPoint=Vector2.new(1,1),
        Position=UDim2.new(1,-14,1,-14),Size=UDim2.fromOffset(260,0),AutomaticSize=Enum.AutomaticSize.Y,ZIndex=15},root)
    ui:List(holder,false,6)
    scope:Add(bus:On("toast",function(message,level)
        if config.data.notifications.sound then sound:Play() end
        if config.data.ui.notificationPosition=="TopRight" then
            holder.AnchorPoint=Vector2.new(1,0); holder.Position=UDim2.new(1,-14,0,55)
        else holder.AnchorPoint=Vector2.new(1,1); holder.Position=UDim2.new(1,-14,1,-14) end
        local card=ui:Card(holder); card.Size=UDim2.new(1,0,0,45); card.ZIndex=16
        local label=ui:Label(card,message,12,ui.t[level] or ui.t.text,true)
        label.Position=UDim2.fromOffset(10,0); label.Size=UDim2.new(1,-20,1,0); label.TextWrapped=true; label.ZIndex=17
        task.delay(4,function() if card.Parent then card:Destroy() end end)
    end))
end
return N
