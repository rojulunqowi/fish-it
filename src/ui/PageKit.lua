--!nonstrict
local Kit={}
Kit.__index=Kit
function Kit.new(ui,body,context)
    return setmetatable({ui=ui,body=body,c=context,bindings={}},Kit)
end
function Kit:Intro(title,subtitle)
    self.ui:Label(self.body,title,24,nil,true)
    local l=self.ui:Label(self.body,subtitle,13,self.ui.t.muted)
    l.TextWrapped=true; l.AutomaticSize=Enum.AutomaticSize.Y
end
function Kit:Section(title)
    local f=self.ui:Card(self.body)
    f.AutomaticSize=Enum.AutomaticSize.Y; f.Size=UDim2.new(1,0,0,0)
    self.ui:Pad(f,14); self.ui:List(f,false,8)
    self.ui:Label(f,title,16,self.ui.t.secondary,true)
    return f
end
function Kit:Text(parent,text,color)
    local l=self.ui:Label(parent,text,13,color or self.ui.t.muted)
    l.TextWrapped=true; l.AutomaticSize=Enum.AutomaticSize.Y
    return l
end
function Kit:Bind(parent,fn)
    local l=self:Text(parent,fn())
    table.insert(self.bindings,function() l.Text=self.ui:Translate(fn()) end)
    return l
end
function Kit:Refresh()
    for _,fn in ipairs(self.bindings) do local ok,err=pcall(fn); if not ok then warn("AZVA view: "..tostring(err)) end end
end
function Kit:Row(parent)
    local f=self.ui:New("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,36),AutomaticSize=Enum.AutomaticSize.Y},parent)
    local layout=self.ui:List(f,true,7)
    layout.Wraps=true
    return f
end
function Kit:Button(parent,text,fn,accent)
    local b=self.ui:Button(parent,text,function()
        local ok,err=pcall(fn)
        if not ok then self.c.logger:Write("ERROR","UI","Action failed"); self.c.notify:Show("Action failed","error") end
    end,accent)
    b.Size=UDim2.fromOffset(math.clamp(#text*8+24,75,180),34)
    return b
end
function Kit:Toggle(parent,title,path,after)
    return self.ui:Toggle(parent,title,self:Get(path),function(v)
        self.c.config:Set(path,v)
        if after then after(v) end
    end)
end
function Kit:Get(path)
    local v=self.c.config.data
    for _,key in ipairs(string.split(path,".")) do v=v[key] end
    return v
end
function Kit:Slider(parent,title,path,min,max,step)
    self.ui:Slider(parent,title,self:Get(path),min,max,step,function(v) self.c.config:Set(path,v) end)
end
function Kit:Input(parent,placeholder,path)
    return self.ui:Input(parent,placeholder,self:Get(path),function(v) self.c.config:Set(path,v) end)
end
function Kit:Select(parent,title,values,current,fn)
    self:Text(parent,title)
    local row=self:Row(parent)
    self:Button(row,current .. "  ▾",function()
        local actions={}
        for _,v in ipairs(values) do table.insert(actions,{text=v,run=function() fn(v); self.c.refresh() end,primary=v==current}) end
        self.c.modal(title,"Choose an option",actions)
    end)
end
function Kit:Module(parent,name)
    local m=self.c.manager.modules[name]
    self.ui:Toggle(parent,name,m.Enabled,function(v)
        if v then self.c.manager:Start(name) else self.c.manager:Stop(name) end
        if m.Enabled ~= v then self.c.refresh() end
    end)
end
function Kit:ListRecords(parent,fn,empty)
    self:Bind(parent,function()
        local lines=fn()
        return #lines > 0 and table.concat(lines,"\n") or empty
    end)
end
return Kit
