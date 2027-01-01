--!nonstrict
local UI = {}
UI.__index = UI
function UI.new(theme, tween, reduced, dictionary)
    return setmetatable({ t=theme, tween=tween, reduced=reduced, dictionary=dictionary or {} },UI)
end
function UI:Translate(text) return self.dictionary[text] or text end
function UI:New(class, props, parent)
    local obj = Instance.new(class)
    for k,v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end
function UI:Round(obj,r)
    self:New("UICorner",{CornerRadius=UDim.new(0,r or 10)},obj)
end
function UI:Border(obj)
    self:New("UIStroke",{Color=self.t.border,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},obj)
end
function UI:Pad(obj,n)
    self:New("UIPadding",{PaddingLeft=UDim.new(0,n),PaddingRight=UDim.new(0,n),PaddingTop=UDim.new(0,n),PaddingBottom=UDim.new(0,n)},obj)
end
function UI:List(obj, horizontal, gap)
    return self:New("UIListLayout",{FillDirection=horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,gap or 8)},obj)
end
function UI:Label(parent,text,size,color,weight)
    return self:New("TextLabel",{BackgroundTransparency=1,Text=self:Translate(text),TextColor3=color or self.t.text,
        Font=weight and Enum.Font.GothamMedium or Enum.Font.Gotham,TextSize=size or 14,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,
        Size=UDim2.new(1,0,0,(size or 14)+8)},parent)
end
function UI:Button(parent,text,callback,accent)
    local base = accent and self.t.primary or self.t.card
    local b = self:New("TextButton",{Text=self:Translate(text),Font=Enum.Font.GothamMedium,TextSize=13,TextColor3=self.t.text,
        BackgroundColor3=base,AutoButtonColor=false,Size=UDim2.new(0,130,0,34)},parent)
    self:Round(b,8); self:Border(b)
    local function shade(color)
        if self.reduced() then b.BackgroundColor3=color
        else self.tween:Create(b,TweenInfo.new(0.14),{BackgroundColor3=color}):Play() end
    end
    b.MouseEnter:Connect(function() shade(base:Lerp(self.t.accent,0.19)) end)
    b.MouseLeave:Connect(function() shade(base) end)
    b.Activated:Connect(callback)
    return b
end
function UI:Tooltip(obj,text)
    local tip
    local hovering=false
    obj.MouseEnter:Connect(function()
        hovering=true
        task.delay(0.5,function()
            if not hovering or not obj.Parent then return end
            if tip then tip:Destroy() end
            tip=self:New("TextLabel",{Text=self:Translate(text),TextColor3=self.t.text,BackgroundColor3=self.t.sidebar,
                Font=Enum.Font.Gotham,TextSize=12,TextWrapped=true,Position=UDim2.new(0,0,1,3),
                Size=UDim2.fromOffset(180,44),ZIndex=12},obj)
            self:Round(tip,7); self:Border(tip)
        end)
    end)
    obj.MouseLeave:Connect(function() hovering=false; if tip then tip:Destroy(); tip=nil end end)
end
function UI:Card(parent)
    local f=self:New("Frame",{BackgroundColor3=self.t.card,Size=UDim2.new(1,0,0,100)},parent)
    self:Round(f,12); self:Border(f)
    return f
end
function UI:Input(parent,placeholder,value,onCommit)
    local b=self:New("TextBox",{Text=value or "",PlaceholderText=self:Translate(placeholder),PlaceholderColor3=self.t.muted,
        TextColor3=self.t.text,BackgroundColor3=self.t.bg,Font=Enum.Font.Gotham,TextSize=13,
        ClearTextOnFocus=false,Size=UDim2.new(1,0,0,36)},parent)
    self:Round(b,8); self:Border(b)
    b.FocusLost:Connect(function(enter) onCommit(b.Text,enter) end)
    return b
end
function UI:Toggle(parent,title,initial,callback)
    local row=self:New("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,36)},parent)
    self:Label(row,title,14).Size=UDim2.new(1,-65,1,0)
    local state=initial
    local b=self:New("TextButton",{Text="",AutoButtonColor=false,BackgroundColor3=self.t.border},row)
    self:Round(b,20)
    b.Size=UDim2.fromOffset(48,25); b.Position=UDim2.new(1,-48,0.5,-12)
    local knob=self:New("Frame",{Size=UDim2.fromOffset(17,17),BackgroundColor3=self.t.text},b)
    self:Round(knob,20)
    local function draw()
        b.BackgroundColor3=state and self.t.primary or self.t.border
        knob.Position=state and UDim2.new(1,-21,0,4) or UDim2.fromOffset(4,4)
    end
    draw()
    b.Activated:Connect(function() state=not state; draw(); callback(state) end)
    return row
end
function UI:Slider(parent,title,value,min,max,step,callback)
    local row=self:New("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,58)},parent)
    local label=self:Label(row,title .. "  " .. tostring(value),13)
    local track=self:New("TextButton",{Text="",AutoButtonColor=false,BackgroundTransparency=1,
        Position=UDim2.new(0,0,0,30),Size=UDim2.new(1,0,0,24)},row)
    local rail=self:New("Frame",{BackgroundColor3=self.t.border,Position=UDim2.new(0,0,0.5,-4),Size=UDim2.new(1,0,0,8)},track)
    self:Round(rail,8)
    local fill=self:New("Frame",{BackgroundColor3=self.t.primary,Size=UDim2.new((value-min)/(max-min),0,1,0)},rail)
    self:Round(fill,8)
    local function set(x)
        local ratio=math.clamp((x-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1)
        local v=math.clamp(min+math.round((ratio*(max-min))/step)*step,min,max)
        fill.Size=UDim2.new((v-min)/(max-min),0,1,0)
        label.Text=title .. "  " .. tostring(math.round(v*100)/100)
        callback(v)
    end
    -- Input connections belong to the GUI instance, avoiding global drag listeners.
    track.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then set(i.Position.X) end
    end)
    track.InputChanged:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then
            local input=game:GetService("UserInputService")
            if input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or i.UserInputType==Enum.UserInputType.Touch then set(i.Position.X) end
        end
    end)
end
return UI
