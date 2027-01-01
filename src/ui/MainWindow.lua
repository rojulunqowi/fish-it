--!nonstrict
local Window={}
Window.__index=Window
function Window.new(c,load,scopeFactory)
    local self=setmetatable({c=c,load=load,scope=scopeFactory.new(),page=c.config.data.ui.defaultPage,visible=true,drag=nil},Window)
    local dictionary=load("data/Translations")[c.config.data.language]
    local ui=load("ui/Components").new(load("ui/Theme").get(c.config.data.theme),c.runtime.services.TweenService,function() return not c.config.data.ui.animations end,dictionary)
    self.ui=ui
    local playerGui=c.runtime.player and c.runtime.player:FindFirstChildOfClass("PlayerGui")
    assert(playerGui,"PlayerGui unavailable")
    local gui=ui:New("ScreenGui",{Name="AZVA_Fish_It",ResetOnSpawn=false,IgnoreGuiInset=false,ZIndexBehavior=Enum.ZIndexBehavior.Global},playerGui)
    self.gui=gui
    local window=ui:New("Frame",{Name="Window",BackgroundColor3=ui.t.bg,AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(900,620),ClipsDescendants=true},gui)
    self.window=window; ui:Round(window,16); ui:Border(window)
    local scale=ui:New("UIScale",{Scale=1},window); self.scale=scale
    local restore=ui:Button(gui,"AZVA  ◈",function() self:SetVisible(true) end,true)
    restore.AnchorPoint=Vector2.new(1,0); restore.Position=UDim2.new(1,-16,0,12); restore.Size=UDim2.fromOffset(90,34); restore.Visible=false
    self.restore=restore
    local input=c.runtime.services.UserInputService
    local function resize()
        local camera=workspace.CurrentCamera
        local size=camera and camera.ViewportSize or Vector2.new(1000,700)
        local narrow=size.X<760
        local changed=self.narrow~=narrow
        self.narrow=narrow
        if narrow then
            scale.Scale=c.config.data.ui.scale
            window.Size=UDim2.fromOffset(math.max(280,(size.X-16)/scale.Scale),math.max(300,(size.Y-24)/scale.Scale))
        else
            window.Size=UDim2.fromOffset(900,620)
            scale.Scale=math.min(c.config.data.ui.scale,math.max(0.3,math.min((size.X-20)/900,(size.Y-30)/620)))
        end
        if changed then window.Position=UDim2.fromScale(0.5,0.5) end
        window.BackgroundTransparency=c.config.data.ui.transparency
        if changed and self.shell then self:Render() end
    end
    resize()
    self.scope:Add(c.runtime.services.RunService.Heartbeat:Connect(function()
        local camera=workspace.CurrentCamera
        local size=camera and camera.ViewportSize or Vector2.zero
        if self.lastSize~=size or self.lastScale~=c.config.data.ui.scale or self.lastTransparency~=c.config.data.ui.transparency then
            self.lastSize=size; self.lastScale=c.config.data.ui.scale; self.lastTransparency=c.config.data.ui.transparency; resize()
        end
    end))
    self.scope:Add(input.InputChanged:Connect(function(i)
        if self.drag and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
            local delta=Vector2.new(i.Position.X,i.Position.Y)-self.drag.start
            local p=self.drag.position
            window.Position=UDim2.new(p.X.Scale,p.X.Offset+delta.X,p.Y.Scale,p.Y.Offset+delta.Y)
        end
    end))
    self.scope:Add(input.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then self.drag=nil end
    end))
    self.scope:Add(input.InputBegan:Connect(function(i)
        if i.KeyCode==Enum.KeyCode.Escape and self.closeModal then self.closeModal(); self.closeModal=nil end
    end))
    load("ui/Notifications").attach(ui,gui,self.scope,c.bus,c.config)
    self:Render()
    self:SetVisible(c.config.data.ui.startup)
    return self
end
function Window:SetVisible(v)
    self.visible=v; self.window.Visible=v; self.restore.Visible=not v
    if not v and self.closeModal then self.closeModal(); self.closeModal=nil end
end
function Window:Navigate(page)
    self.page=page; self:SetVisible(true); self:Render()
end
function Window:Modal(title,description,actions)
    if self.closeModal then self.closeModal() end
    local close=self.load("ui/Modal").show(self.ui,self.gui,title,description,actions)
    self.closeModal=close
    return close
end
function Window:Edit(title,value,callback,readonly)
    if self.closeModal then self.closeModal() end
    local ui=self.ui
    local overlay=ui:New("Frame",{BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.35,Size=UDim2.fromScale(1,1),ZIndex=20},self.gui)
    local panel=ui:New("Frame",{BackgroundColor3=ui.t.card,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(440,230),ZIndex=21},overlay)
    ui:Round(panel,12); ui:Border(panel); ui:Pad(panel,14); ui:List(panel,false,9)
    local label=ui:Label(panel,title,17,nil,true); label.ZIndex=22
    local box=ui:New("TextBox",{Text=value,TextEditable=not readonly,MultiLine=true,ClearTextOnFocus=false,TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextColor3=ui.t.text,
        BackgroundColor3=ui.t.bg,Font=Enum.Font.Code,TextSize=13,Size=UDim2.new(1,0,0,110),ZIndex=22},panel)
    ui:Round(box,8)
    local function close() if overlay.Parent then overlay:Destroy() end; self.closeModal=nil end
    self.closeModal=close
    local b=ui:Button(panel,readonly and "Done" or "Apply",function() local text=box.Text; close(); if not readonly then callback(text) end end,true)
    b.ZIndex=22; b.Size=UDim2.new(1,0,0,32)
    local cancel=ui:Button(panel,"Cancel",close); cancel.ZIndex=22; cancel.Size=UDim2.new(1,0,0,30)
end
function Window:Search()
    if self.closeModal then self.closeModal() end
    local ui=self.ui
    local overlay=ui:New("Frame",{BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.35,Size=UDim2.fromScale(1,1),ZIndex=20},self.gui)
    local panel=ui:New("Frame",{BackgroundColor3=ui.t.card,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(360,430),ZIndex=21},overlay)
    ui:Round(panel,12); ui:Pad(panel,14); ui:List(panel,false,5)
    local box=ui:New("TextBox",{Text="",PlaceholderText="Search pages",TextColor3=ui.t.text,PlaceholderColor3=ui.t.muted,
        BackgroundColor3=ui.t.bg,Font=Enum.Font.Gotham,TextSize=14,Size=UDim2.new(1,0,0,34),ZIndex=22},panel)
    ui:Round(box,8)
    local buttons={}
    local function close() if overlay.Parent then overlay:Destroy() end; self.closeModal=nil end
    self.closeModal=close
    for _,page in ipairs(self.load("ui/Sidebar").pages) do
        local b=ui:Button(panel,page,function() close(); self:Navigate(page) end)
        b.ZIndex=22; b.Size=UDim2.new(1,0,0,30); buttons[page]=b
    end
    local b=ui:Button(panel,"Close",close); b.ZIndex=22; b.Size=UDim2.new(1,0,0,30)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        for page,button in pairs(buttons) do
            button.Visible=string.find(string.lower(page),string.lower(box.Text),1,true)~=nil
                or string.find(string.lower(ui:Translate(page)),string.lower(box.Text),1,true)~=nil
        end
    end)
    box:CaptureFocus()
end
function Window:Console()
    if self.closeModal then self.closeModal() end
    local ui,c=self.ui,self.c
    local overlay=ui:New("Frame",{BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.35,Size=UDim2.fromScale(1,1),ZIndex=20},self.gui)
    local panel=ui:New("Frame",{BackgroundColor3=ui.t.card,AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5),Size=UDim2.new(0.85,0,0.75,0),ZIndex=21},overlay)
    ui:Round(panel,12); ui:Border(panel); ui:Pad(panel,12)
    local title=ui:Label(panel,"Activity console",17,nil,true); title.ZIndex=22
    local row=ui:New("Frame",{BackgroundTransparency=1,Position=UDim2.fromOffset(0,31),Size=UDim2.new(1,0,0,34),ZIndex=22},panel)
    ui:List(row,true,4)
    local scroll=ui:New("ScrollingFrame",{BackgroundColor3=ui.t.bg,BorderSizePixel=0,Position=UDim2.fromOffset(0,72),
        Size=UDim2.new(1,0,1,-112),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,ZIndex=22},panel)
    ui:Pad(scroll,7)
    ui:List(scroll,false,3)
    local filter="All"
    local function draw()
        for _,obj in ipairs(scroll:GetChildren()) do if obj:IsA("TextLabel") then obj:Destroy() end end
        for _,entry in ipairs(c.logger.entries) do
            if filter=="All" or entry.level==filter then
                local l=ui:Label(scroll,os.date("%H:%M:%S",entry.time).."  ["..entry.level.."]  "..entry.source.."  ·  "..entry.message,12,ui.t[entry.level=="ERROR" and "error" or entry.level=="WARNING" and "warning" or "text"])
                l.TextWrapped=true; l.AutomaticSize=Enum.AutomaticSize.Y; l.ZIndex=23
            end
        end
    end
    for _,entry in ipairs({{"All","All"},{"Info","INFO"},{"OK","SUCCESS"},{"Error","ERROR"},{"Warn","WARNING"},{"Debug","DEBUG"}}) do
        local b=ui:Button(row,entry[1],function() filter=entry[2]; draw() end)
        b.Size=UDim2.fromOffset(self.narrow and 44 or 75,30); b.ZIndex=23
    end
    local connection=c.bus:On("log",draw)
    local function close()
        connection()
        if overlay.Parent then overlay:Destroy() end
        self.closeModal=nil
    end
    self.closeModal=close
    local b=ui:Button(panel,"Close",close)
    b.Position=UDim2.new(1,-90,1,-32); b.Size=UDim2.fromOffset(90,30); b.ZIndex=23
    draw()
end
function Window:Render()
    if self.shell then self.shell:Destroy() end
    local ui,c=self.ui,self.c
    local shell=ui:New("Frame",{BackgroundTransparency=1,Size=UDim2.fromScale(1,1)},self.window)
    self.shell=shell
    local side=self.load("ui/Sidebar").build(ui,shell,self.narrow or c.config.data.ui.sidebarCollapsed,self.page,
        function(page) self:Navigate(page) end,function() c.config:Set("ui.sidebarCollapsed",not c.config.data.ui.sidebarCollapsed); self:Render() end)
    local width=side.Size.X.Offset
    local main=ui:New("Frame",{BackgroundTransparency=1,Position=UDim2.fromOffset(width,0),Size=UDim2.new(1,-width,1,0)},shell)
    local bar=self.load("ui/Topbar").build(ui,main,self.page,{
        search=function() self:Search() end,
        notifications=function()
            local lines={}
            for i,e in ipairs(c.logger.entries) do if i>8 then break end; table.insert(lines,os.date("%H:%M:%S",e.time) .. "  " .. e.message) end
            self:Modal("Recent activity",#lines>0 and table.concat(lines,"\n") or "No activity")
        end,
        minimize=function() self:SetVisible(false) end,
        close=function() self:Modal("Close hub","Stop all modules and close AZVA Fish It?",{{text="Close hub",run=function() c.destroy() end,primary=true}}) end,
    },self.narrow)
    bar.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            self.drag={start=Vector2.new(i.Position.X,i.Position.Y),position=self.window.Position}
        end
    end)
    local scroll=ui:New("ScrollingFrame",{BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromOffset(0,48),
        Size=UDim2.new(1,0,1,-72),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollBarThickness=4,ScrollBarImageColor3=ui.t.primary},main)
    ui:Pad(scroll,c.config.data.ui.compact and 12 or 18); ui:List(scroll,false,c.config.data.ui.compact and 8 or 13)
    local footer=ui:Label(main,"  AZVA  /  LOCAL SESSION     •     " .. c.gameStatus,10,ui.t.muted)
    footer.Position=UDim2.new(0,0,1,-24); footer.Size=UDim2.new(1,0,0,24)
    local kit=self.load("ui/PageKit").new(ui,scroll,c)
    kit.narrow=self.narrow
    self.kit=kit
    local id=self.page=="Fish Filter" and "FishFilter" or self.page
    local ok,err=pcall(function() self.load("ui/Pages/"..id)(kit) end)
    self.lastRenderOK=ok
    if not ok then c.logger:Write("ERROR","UI","Page failed to render"); kit:Text(scroll,"Page unavailable. Check the activity log.") end
end
function Window:Refresh() self:Render() end
function Window:Tick() if self.visible and self.kit then self.kit:Refresh() end end
function Window:Destroy()
    if self.closeModal then self.closeModal(); self.closeModal=nil end
    self.scope:Clean()
    if self.gui then self.gui:Destroy() end
end
return Window
