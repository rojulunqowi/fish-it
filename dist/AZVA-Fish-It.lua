-- AZVA Fish It 1.1.0 | generated from modular source
local factories, cache = {}, {}
factories["core/Bootstrap"] = function()
--!nonstrict
local Bootstrap={}
function Bootstrap.start(load)
    local runtime=load("services/RuntimeCapabilities").detect()
    assert(runtime.capabilities.UI=="Available","AZVA requires a local Roblox client with PlayerGui")
    local bus=load("core/EventBus").new()
    local scopeFactory=load("core/CleanupManager")
    local scope=scopeFactory.new()
    local logger=load("core/Logger").new(bus)
    local config=load("services/ConfigService").new(runtime.services.HttpService,load("data/DefaultConfig"),bus)
    local state=load("core/StateManager").new(bus)
    local manager=load("core/ModuleManager").new(scopeFactory,logger)
    local notify=load("services/NotificationService").new(config,bus)
    local storage=load("services/StorageService").new(runtime,config,logger)
    local data=load("services/DataService").new(state,bus,logger)
    local c={runtime=runtime,bus=bus,logger=logger,config=config,state=state,manager=manager,notify=notify,
        storage=storage,data=data,started=os.clock(),gameStatus=load("services/GameDetector").detect()}
    c.library=load("services/LibraryService").new(config)
    c.waypoints=load("services/WaypointService").new(config,runtime,state)
    c.presets=load("data/FishingPresets")
    c.actions=load("services/ActionService").new(bus,logger)
    c.salePlanner=load("services/SalePlanner")
    local Base=load("core/ModuleBase")
    for _,id in ipairs({"FishingMonitor","EventMonitor","PerformanceMonitor","CameraController","WebhookManager","FishingControl","GameAutomation","AutoSell","ShopMonitor","AutoBuy"}) do
        manager:Register(load("modules/"..id)(Base),c)
    end
    storage:Load()
    logger.debug=config.data.performance.debug
    local window
    local monitored
    local destroyed=false
    c.navigate=function(page) if window then window:Navigate(page) end end
    c.refresh=function() if window then window:Refresh() end end
    c.modal=function(...) if window then window:Modal(...) end end
    c.edit=function(...) if window then window:Edit(...) end end
    c.console=function() if window then window:Console() end end
    c.confirm=function(title,message,fn)
        if window then window:Modal(title,message,{{text="Confirm",run=fn,primary=true}}) end
    end
    c.runOfficial=function(name,payload,label)
        if not c.actions:Has(name) then notify:Show("Official action unavailable","warning"); return end
        c.confirm(label,"Confirm this game action?",function()
            local ok,err=c.actions:Run(name,payload,function(passed)
                notify:Show(passed and (label.." completed") or (label.." failed"),passed and "success" or "warning")
            end)
            if not ok then notify:Show(err,"warning") end
        end)
    end
    c.setWebhook=function(enabled)
        if enabled and (runtime.capabilities.HTTP~="Available" or config.data.webhook.url=="") then
            notify:Show("A valid endpoint and HTTP support are required","warning")
            if window then window:Refresh() end
            return false
        end
        config:Set("webhook.enabled",enabled)
        config:Set("notifications.webhookAlerts",enabled)
        if enabled then manager:Start("WebhookManager") else manager:Stop("WebhookManager") end
        if window then window:Refresh() end
        return true
    end
    c.stopAll=function()
        manager:StopAll()
        if window and window.closeModal then window.closeModal(); window.closeModal=nil end
        data.paused=true
        state:Change("activeEvents",{})
        state:Change("activity","Unknown")
        state:Change("activityAt",nil)
        logger:Write("INFO","Hub","All modules stopped")
        notify:Show("All modules stopped","success")
        if window then window:Refresh() end
    end
    c.reload=function()
        if destroyed then return end
        if window then window:Destroy(); window=nil end
        window=load("ui/MainWindow").new(c,load,scopeFactory)
        logger:Write("INFO","UI","Interface loaded")
    end
    c.applyConfig=function()
        local desired=table.clone(config.data.modules)
        local webhook=config.data.webhook.enabled
        manager:StopAll()
        data.paused=false
        for name,key in pairs(monitored) do
            config:Set("modules."..key,desired[key])
            if desired[key] then manager:Start(name) end
        end
        if webhook and config.data.webhook.url~="" and runtime.capabilities.HTTP=="Available" then
            manager:Start("WebhookManager")
        else
            config:Set("webhook.enabled",false)
            config:Set("notifications.webhookAlerts",false)
        end
        c.reload()
    end
    c.destroy=function()
        if destroyed then return end
        destroyed=true
        if manager.modules.WebhookManager.Enabled then
            task.spawn(function() pcall(function() manager.modules.WebhookManager:Session(true) end) end)
        end
        manager:Destroy()
        c.actions:Destroy()
        scope:Clean()
        if window then window:Destroy(); window=nil end
        bus:Destroy()
    end
    scope:Add(bus:On("config",function() logger.debug=config.data.performance.debug end))
    scope:Add(bus:On("actionsChanging",function()
        for _,name in ipairs({"FishingControl","GameAutomation","AutoSell","AutoBuy"}) do manager:Stop(name) end
    end))
    scope:Add(bus:On("actions",function() if window then window:Refresh() end end))
    monitored={FishingMonitor="fishingMonitor",EventMonitor="eventMonitor",PerformanceMonitor="performanceMonitor",ShopMonitor="shopMonitor"}
    scope:Add(bus:On("state",function(key)
        if key=="rarityOrder" then manager:Stop("AutoSell") end
        if key=="rarityOrder" and window and (window.page=="Shop" or window.page=="Fish Filter") then window:Refresh() end
        if key=="locations" and window and window.page=="Teleport" then window:Refresh() end
    end))
    scope:Add(bus:On("module",function(name,enabled)
        local key=monitored[name]
        if key and enabled then data.paused=false end
        if key and config.data.modules[key]~=enabled then config:Set("modules."..key,enabled) end
    end))
    scope:Add(bus:On("log",function(entry)
        if entry.level=="ERROR" and config.data.notifications.errorAlerts then notify:Show("Error in "..entry.source,"error") end
    end))
    local bridge=Instance.new("BindableFunction")
    bridge.Name="AZVA_Fish_It_Bridge"
    bridge.OnInvoke=function(kind,payload)
        if destroyed then return false,"Hub closed" end
        if kind=="registerActions" then return c.actions:Register(payload) end
        return data:Observe(kind,payload)
    end
    bridge.Parent=runtime.player:WaitForChild("PlayerGui")
    scope:Add(function() bridge.OnInvoke=nil; bridge:Destroy() end)
    load("services/InputService").bind(runtime.services.UserInputService,config,scope,{
        toggleUI=function() if window then window:SetVisible(not window.visible) end end,
        emergencyClose=function() c.destroy() end,
        dashboard=function() c.navigate("Dashboard") end,
        stopAll=function() c.stopAll() end,
    })
    c.reload()
    for name,key in pairs(monitored) do
        if config.data.modules[key] then manager:Start(name) end
    end
    if config.data.webhook.enabled and config.data.webhook.url~="" and runtime.capabilities.HTTP=="Available" then
        manager:Start("WebhookManager")
        task.spawn(function() if not destroyed then pcall(function() manager.modules.WebhookManager:Session(false) end) end end)
    elseif config.data.webhook.enabled then
        config:Set("webhook.enabled",false)
        config:Set("notifications.webhookAlerts",false)
        logger:Write("WARNING","Webhook","Delivery unavailable without an endpoint and HTTP support")
    end
    logger:Write("INFO","Hub","Session started")
    local alive=true
    scope:Add(function() alive=false end)
    local ticker=task.spawn(function()
        while alive do
            task.wait(1)
            if alive and window then window:Tick() end
        end
    end)
    scope:Add(function()
        if ticker and ticker~=coroutine.running() then task.cancel(ticker) end
    end)
    local app={}
    function app:Observe(kind,payload)
        if destroyed then return false,"Hub closed" end
        local ok,err=data:Observe(kind,payload)
        if not ok then logger:Write("WARNING","Adapter","Observation rejected") end
        return ok,err
    end
    function app:RegisterActions(providers)
        if destroyed then return false,"Hub closed" end
        return c.actions:Register(providers)
    end
    function app:StopAll() if not destroyed then c.stopAll() end end
    function app:Navigate(page)
        if destroyed then return false end
        for _,name in ipairs(load("ui/Sidebar").pages) do
            if page==name then c.navigate(page); return true end
        end
        return false
    end
    function app:SetVisible(visible) if window then window:SetVisible(visible) end end
    function app:GetDiagnostics()
        return {pageRendered=window and window.lastRenderOK or false,errors=logger.errors,activeModules=manager:Count()}
    end
    function app:Destroy() c.destroy() end
    return app
end
return Bootstrap

end
factories["core/CleanupManager"] = function()
--!strict
local Scope = {}
Scope.__index = Scope
function Scope.new(): any
    return setmetatable({ items = {}, closed = false }, Scope)
end
function Scope:Add(item: any): any
    if self.closed then
        if typeof(item) == "RBXScriptConnection" then item:Disconnect() elseif type(item) == "function" then item() end
    else
        table.insert(self.items, item)
    end
    return item
end
function Scope:Clean()
    if self.closed then return end
    self.closed = true
    for i = #self.items, 1, -1 do
        local item = self.items[i]
        local ok, err = pcall(function()
            if typeof(item) == "RBXScriptConnection" then item:Disconnect()
            elseif type(item) == "function" then item() end
        end)
        if not ok then warn("AZVA cleanup: " .. tostring(err)) end
    end
    table.clear(self.items)
end
return Scope

end
factories["core/EventBus"] = function()
--!strict
local Bus = {}
Bus.__index = Bus
function Bus.new(): any
    return setmetatable({ listeners = {}, nextId = 0 }, Bus)
end
function Bus:On(topic: string, callback: (...any) -> ()): () -> ()
    self.nextId += 1
    local id = self.nextId
    local list = self.listeners[topic] or {}
    self.listeners[topic] = list
    list[id] = callback
    return function() list[id] = nil end
end
function Bus:Emit(topic: string, ...: any)
    local list = self.listeners[topic]
    if not list then return end
    local snapshot = table.clone(list)
    for id, callback in pairs(snapshot) do
        if list[id] then
            local ok, err = pcall(callback, ...)
            if not ok then warn("AZVA event: " .. tostring(err)) end
        end
    end
end
function Bus:Destroy() table.clear(self.listeners) end
return Bus

end
factories["core/Logger"] = function()
--!strict
local Logger = {}
Logger.__index = Logger
function Logger.new(bus: any): any
    return setmetatable({ entries = {}, errors = 0, bus = bus, debug = false }, Logger)
end
function Logger:Write(level: string, source: string, message: string)
    if level == "DEBUG" and not self.debug then return end
    if level == "ERROR" then self.errors += 1 end
    local entry = { time = os.time(), level = level, source = source, message = message }
    table.insert(self.entries, 1, entry)
    if #self.entries > 150 then table.remove(self.entries) end
    self.bus:Emit("log", entry)
end
function Logger:Clear() table.clear(self.entries) end
return Logger

end
factories["core/ModuleBase"] = function()
--!strict
local Base = {}
Base.__index = Base
function Base.new(name: string): any
    return setmetatable({ Name = name, Enabled = false, Context = nil, Scope = nil }, Base)
end
function Base:Init(context: any) self.Context = context end
function Base:Start() end
function Base:Stop() end
function Base:Destroy() self:Stop(); self.Context = nil end
function Base:GetStatus(): boolean return self.Enabled end
return Base

end
factories["core/ModuleManager"] = function()
--!strict
local Manager = {}
Manager.__index = Manager
function Manager.new(scopeFactory: any, logger: any): any
    return setmetatable({ modules = {}, order = {}, scopeFactory = scopeFactory, logger = logger }, Manager)
end
function Manager:Register(module: any, context: any)
    assert(not self.modules[module.Name], "Duplicate module")
    self.modules[module.Name] = module
    table.insert(self.order, module.Name)
    module.Enabled = false
    local ok, err = pcall(function() module:Init(context) end)
    if not ok then self.logger:Write("ERROR", module.Name, "Initialization failed: " .. tostring(err)) end
end
function Manager:Start(name: string): boolean
    local m = self.modules[name]
    if not m or m.Enabled then return false end
    m.Scope = self.scopeFactory.new()
    m.Enabled = true
    local ok, err = pcall(function() m:Start() end)
    if not ok then
        m.Enabled = false
        m.Scope:Clean()
        self.logger:Write("ERROR", name, "Start failed: " .. tostring(err))
        return false
    end
    if not m.Enabled then return false end
    self.logger:Write("SUCCESS", name, "Module started")
    self.logger.bus:Emit("module",name,true)
    return true
end
function Manager:Stop(name: string): boolean
    local m = self.modules[name]
    if not m or not m.Enabled then return false end
    m.Enabled = false
    local ok, err = pcall(function() m:Stop() end)
    if m.Scope then m.Scope:Clean(); m.Scope = nil end
    if not ok then self.logger:Write("ERROR", name, "Stop failed: " .. tostring(err)) end
    self.logger:Write("INFO", name, "Module stopped")
    self.logger.bus:Emit("module",name,false)
    return true
end
function Manager:StopAll()
    for i = #self.order, 1, -1 do self:Stop(self.order[i]) end
end
function Manager:Count(): number
    local n = 0
    for _, m in pairs(self.modules) do if m.Enabled then n += 1 end end
    return n
end
function Manager:Destroy()
    self:StopAll()
    for _, name in ipairs(self.order) do
        local ok = pcall(function() self.modules[name]:Destroy() end)
        if not ok then self.logger:Write("ERROR", name, "Destroy failed") end
    end
end
return Manager

end
factories["core/StateManager"] = function()
--!strict
local State = {}
State.__index = State
function State.new(bus: any): any
    return setmetatable({ bus = bus, data = { catches = {}, events = {}, activeEvents = {}, inventory = {}, catalog = {}, fishCatalog = {}, rarityOrder = {}, collectionSeen = {}, sizeRanges = {}, locations = {}, priceHistory = {}, locationHistory = {}, activity = "Unknown", activityAt = nil, inventoryHistory = {}, purchases = {} } }, State)
end
function State:Change(key: string, value: any)
    self.data[key] = value
    self.bus:Emit("state", key, value)
end
function State:Prepend(key: string, value: any, limit: number?)
    local list = self.data[key]
    table.insert(list, 1, value)
    if #list > (limit or 200) then table.remove(list) end
    self.bus:Emit("state", key, list)
end
return State

end
factories["data/DefaultConfig"] = function()
--!strict
return {
    version = "1.1.0", theme = "Purple", language = "en",
    ui = { scale = 1, sidebarCollapsed = false, animations = true, compact = false, transparency = 0.03, notificationPosition = "BottomRight", defaultPage = "Dashboard", startup = true },
    keybinds = { toggleUI = "RightShift", emergencyClose = "End", dashboard = "F4", stopAll = "F8" },
    notifications = { enabled = true, eventAlerts = true, errorAlerts = true, sound = false, webhookAlerts = false, cooldown = 30 },
    performance = { updateInterval = 2, monitorInterval = 5, debug = false },
    modules = { fishingMonitor = false, eventMonitor = true, performanceMonitor = true, shopMonitor = true },
    fishing = { preset = "Default", timeout = 60, notify = true, autoStop = false },
    events = { pirateChest = true, lochNess = true, totem = true, weather = true, special = true },
    reminders = { enabled = true, seconds = 30 },
    automation = { spawnTotem = false, claimChest = false, lochNess = false, totemInterval = 300 },
    sell = { selected = {}, protectRarity = "Rare" },
    buy = { selected = {}, budget = 0 },
    shopAlerts = { price = true, availability = true },
    filter = { name = "", rarity = "", mutation = "", minSize = 0, collection = "", favoritesOnly = false },
    camera = { speed = 24, sensitivity = 0.2, fov = 70 },
    webhook = { enabled = false, url = "", categories = { session = false, event = true, activity = false, error = true, warning = false, config = false } },
    favorites = {}, waypoints = {},
}

end
factories["data/FishingPresets"] = function()
--!strict
return {
    Default = { timeout = 60, interval = 5 },
    Casual = { timeout = 120, interval = 10 },
    Performance = { timeout = 45, interval = 2 },
}

end
factories["data/Translations"] = function()
--!strict
return {
    id = {
        Dashboard="Dasbor", Fishing="Memancing", ["Fish Filter"]="Filter Ikan", Events="Acara",
        Teleport="Lokasi", Shop="Toko", Visual="Visual", Webhook="Webhook", Settings="Pengaturan",
        Search="Cari", Close="Tutup", Cancel="Batal", Apply="Terapkan", Done="Selesai",
        ["Session overview"]="Ringkasan sesi", ["Quick actions"]="Aksi cepat",
        ["System status"]="Status sistem", ["Recent activity"]="Aktivitas terbaru",
        Runtime="Runtime", Game="Game", Session="Sesi", ["Active modules"]="Modul aktif",
        ["Catch events"]="Hasil tangkapan", ["Detected events"]="Acara terdeteksi",
        ["Stop all"]="Hentikan semua", ["Reload UI"]="Muat ulang UI", ["Clear log"]="Hapus log",
        ["Fishing monitor"]="Pemantau memancing", ["Monitoring preset"]="Preset pemantauan",
        ["Activity history"]="Riwayat aktivitas", ["Filter settings"]="Pengaturan filter",
        ["Name contains"]="Nama mengandung", Rarity="Kelangkaan", Mutation="Mutasi",
        Collection="Koleksi", ["Minimum size"]="Ukuran minimum", ["Favorites only"]="Favorit saja",
        ["Catch history"]="Riwayat tangkapan", Favorites="Favorit", ["Add favorite"]="Tambah favorit",
        Remove="Hapus", ["Sort A–Z"]="Urut A–Z", ["Event monitor"]="Pemantau acara",
        ["Event notifications"]="Notifikasi acara", ["Alert cooldown (s)"]="Jeda notifikasi (d)",
        ["Event history"]="Riwayat acara", ["Current position"]="Posisi saat ini",
        ["Save position"]="Simpan posisi", ["Saved waypoints"]="Titik tersimpan",
        Rename="Ganti nama", Delete="Hapus", ["Location history"]="Riwayat lokasi",
        Inventory="Inventaris", ["Merchant catalog"]="Katalog pedagang", ["Inventory history"]="Riwayat inventaris",
        Camera="Kamera", ["Movement speed"]="Kecepatan gerak", Sensitivity="Sensitivitas",
        ["Field of view"]="Sudut pandang", ["Reset camera"]="Atur ulang kamera",
        Performance="Performa", ["Interface appearance"]="Tampilan antarmuka",
        ["UI scale"]="Skala UI", Animations="Animasi", Endpoint="Endpoint",
        ["Save endpoint"]="Simpan endpoint", Clear="Hapus", ["Send test"]="Kirim tes",
        ["Notification categories"]="Kategori notifikasi", ["Enable webhook delivery"]="Aktifkan webhook",
        General="Umum", Theme="Tema", Language="Bahasa", ["Default page"]="Halaman awal",
        ["Open on startup"]="Buka saat mulai", Interface="Antarmuka", ["Window transparency"]="Transparansi jendela",
        ["Collapsed sidebar"]="Bilah samping ringkas", ["Compact spacing"]="Jarak ringkas",
        ["Notification position"]="Posisi notifikasi", Keybinds="Tombol pintas",
        ["Toggle UI"]="Buka/tutup UI", ["Emergency close"]="Tutup darurat",
        ["Quick dashboard"]="Dasbor cepat", ["Stop all modules"]="Hentikan semua modul",
        Notifications="Notifikasi", ["Enable notifications"]="Aktifkan notifikasi",
        ["Notification sound"]="Suara notifikasi", ["Error alerts"]="Peringatan galat",
        ["Webhook alerts"]="Peringatan webhook", ["Update interval (s)"]="Interval pembaruan (d)",
        ["Monitoring frequency (s)"]="Frekuensi pemantauan (d)", ["Debug logging"]="Log debug",
        Configuration="Konfigurasi", Save="Simpan", Load="Muat", Reset="Atur ulang",
        Export="Ekspor", Import="Impor", Emergency="Darurat", Confirm="Konfirmasi",
        Preset="Preset", ["Stuck timeout (s)"]="Batas macet (d)", ["Detection interval (s)"]="Interval deteksi (d)",
        ["Notify when activity is unchanged"]="Beri tahu saat aktivitas tidak berubah",
        ["Stop monitor when stuck"]="Hentikan pemantau saat macet",
        FishingMonitor="Pemantau memancing", EventMonitor="Pemantau acara",
        CameraController="Kontrol kamera", PerformanceMonitor="Pemantau performa",
    }
}

end
factories["modules/AutoBuy"] = function()
--!nonstrict
return function(Base)
    local m=Base.new("AutoBuy")
    function m:Start()
        local c=self.Context
        local cfg=c.config.data.buy
        assert(c.actions:Has("purchase"),"Official purchase unavailable")
        assert(not c.actions.busy.purchase,"Purchase already running")
        assert(#cfg.selected>0 and cfg.budget>0,"Select items and a session budget")
        local selected=table.clone(cfg.selected)
        local budget=cfg.budget
        local attempted={}
        self.spent=0
        self.pending=false
        self.runId=(self.runId or 0)+1
        local runId=self.runId
        local function unchanged()
            return c.config.data.buy.budget==budget and table.concat(c.config.data.buy.selected,"|")==table.concat(selected,"|")
        end
        local function process()
            if not self.Enabled or self.pending then return end
            if not unchanged() then
                c.manager:Stop(self.Name)
                c.notify:Show("Purchase policy changed; auto buy stopped","warning")
                return
            end
            for _,name in ipairs(selected) do
                if not attempted[name] then
                    for _,item in ipairs(c.state.data.catalog) do
                        local category=string.lower(item.category or "")
                        if item.name==name and item.available==true and item.currency=="Game" and item.price
                            and (string.find(category,"weather",1,true) or string.find(category,"charm",1,true))
                            and self.spent+item.price<=budget then
                            attempted[name]=true
                            self.pending=true
                            local price=item.price
                            local ok,err=c.actions:Run("purchase",{name=name,expectedPrice=price,expectedCurrency="Game"},function(passed)
                                if self.runId~=runId then return end
                                self.pending=false
                                if passed then self.spent+=price end
                                if self.Enabled then process() end
                            end)
                            if not ok then self.pending=false; c.notify:Show(err,"warning") end
                            return
                        end
                    end
                end
            end
        end
        self.Scope:Add(c.bus:On("state",function(key) if key=="catalog" then process() end end))
    end
    return m
end

end
factories["modules/AutoSell"] = function()
--!nonstrict
return function(Base)
    local m=Base.new("AutoSell")
    function m:Plan()
        local c=self.Context
        return c.salePlanner.plan(c.state.data.inventory,c.config.data.sell.selected,c.config.data.favorites,c.config.data.sell.protectRarity,c.state.data.rarityOrder)
    end
    function m:Start()
        local c=self.Context
        assert(c.actions:Has("sell"),"Official sell action unavailable")
        assert(#c.config.data.sell.selected>0,"Select items first")
        assert(table.find(c.state.data.rarityOrder,c.config.data.sell.protectRarity),"Official rarity order required")
        local function policy()
            local s=c.config.data.sell
            return s.protectRarity.."|"..table.concat(s.selected,"|").."#"..table.concat(c.config.data.favorites,"|").."#"..table.concat(c.state.data.rarityOrder,"|")
        end
        local authorizedPolicy=policy()
        self.lastSignature=nil
        local function review()
            if not self.Enabled then return end
            if policy()~=authorizedPolicy then
                c.manager:Stop(self.Name)
                c.notify:Show("Sale policy changed; auto sell stopped","warning")
                return
            end
            local plan=self:Plan()
            local signature=c.salePlanner.signature(plan)
            if signature=="" then self.lastSignature=nil; return end
            if signature==self.lastSignature then return end
            self.lastSignature=signature
            local ok,err=c.actions:Run("sell",{items=plan},function(passed)
                c.notify:Show(passed and "Sale completed" or "Sale failed; review inventory","warning")
            end)
            if not ok then c.notify:Show(err,"warning") end
        end
        -- Process only a fresh inventory observation after the user confirms.
        self.Scope:Add(c.bus:On("state",function(key) if key=="inventory" then review() end end))
    end
    return m
end

end
factories["modules/CameraController"] = function()
--!nonstrict
return function(Base)
    local m = Base.new("CameraController")
    function m:Start()
        local c = self.Context
        local camera = workspace.CurrentCamera
        assert(camera, "No current camera")
        local oldType, oldFrame, oldFov = camera.CameraType, camera.CFrame, camera.FieldOfView
        local input = c.runtime.services.UserInputService
        local oldMouse = input.MouseBehavior
        local position = camera.CFrame.Position
        local pitch, yaw = camera.CFrame:ToOrientation()
        camera.CameraType = Enum.CameraType.Scriptable
        self.Scope:Add(function()
            if camera.Parent then
                camera.CameraType, camera.CFrame, camera.FieldOfView = oldType, oldFrame, oldFov
            end
            input.MouseBehavior = oldMouse
        end)
        local actions=c.runtime.services.ContextActionService
        local actionName="AZVA_Fish_It_Freecam"
        actions:BindActionAtPriority(actionName,function()
            return input:GetFocusedTextBox() and Enum.ContextActionResult.Pass or Enum.ContextActionResult.Sink
        end,false,3000,Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D,Enum.KeyCode.Q,Enum.KeyCode.E)
        self.Scope:Add(function() actions:UnbindAction(actionName) end)
        self.Scope:Add(c.runtime.services.RunService.RenderStepped:Connect(function(dt)
            if not camera.Parent or workspace.CurrentCamera ~= camera then return end
            if input:GetFocusedTextBox() then return end
            if input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                local delta = input:GetMouseDelta()
                local sensitivity = c.config.data.camera.sensitivity * 0.01
                yaw -= delta.X*sensitivity
                pitch = math.clamp(pitch-delta.Y*sensitivity,-1.5,1.5)
                input.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
            else input.MouseBehavior = oldMouse end
            local rotation = CFrame.fromOrientation(pitch,yaw,0)
            local direction = Vector3.zero
            if input:IsKeyDown(Enum.KeyCode.W) then direction += Vector3.new(0,0,-1) end
            if input:IsKeyDown(Enum.KeyCode.S) then direction += Vector3.new(0,0,1) end
            if input:IsKeyDown(Enum.KeyCode.A) then direction += Vector3.new(-1,0,0) end
            if input:IsKeyDown(Enum.KeyCode.D) then direction += Vector3.new(1,0,0) end
            if input:IsKeyDown(Enum.KeyCode.E) then direction += Vector3.new(0,1,0) end
            if input:IsKeyDown(Enum.KeyCode.Q) then direction += Vector3.new(0,-1,0) end
            if direction.Magnitude > 0 then position += rotation:VectorToWorldSpace(direction.Unit)*c.config.data.camera.speed*math.min(dt,0.1) end
            camera.CFrame = CFrame.new(position)*rotation
            camera.FieldOfView = c.config.data.camera.fov
        end))
    end
    return m
end

end
factories["modules/EventMonitor"] = function()
--!nonstrict
return function(Base)
    local m = Base.new("EventMonitor")
    function m:Start()
        local c = self.Context
        self.lastAlert = {}
        local reminded={}
        self.Scope:Add(c.bus:On("event",function(event)
            if not event.active then reminded[event.name]=nil end
            c.logger:Write("INFO",self.Name,event.name .. (event.active and " started" or " ended"))
            local prefs = c.config.data.notifications
            local selected=c.config.data.events[event.category]
            if selected==nil then selected=c.config.data.events.special end
            if event.active and selected and prefs.enabled and prefs.eventAlerts then
                local last = self.lastAlert[event.name] or -math.huge
                if os.clock()-last >= prefs.cooldown then
                    self.lastAlert[event.name] = os.clock()
                    c.notify:Show(event.name .. " detected","success")
                end
            end
        end))
        local alive=true
        self.Scope:Add(function() alive=false end)
        local worker=task.spawn(function()
            while alive do
                task.wait(2)
                if not alive then break end
                local prefs=c.config.data.notifications
                local reminder=c.config.data.reminders
                if reminder.enabled and prefs.enabled and prefs.eventAlerts then
                    for name,event in pairs(c.state.data.activeEvents) do
                        local remaining=event.endsAt and event.endsAt-os.time()
                        local selected=c.config.data.events[event.category]
                        if selected==nil then selected=c.config.data.events.special end
                        if selected and remaining and remaining>0 and remaining<=reminder.seconds and reminded[name]~=event.endsAt then
                            reminded[name]=event.endsAt
                            c.notify:Show(name.." ends in "..math.ceil(remaining).."s","warning")
                        end
                    end
                end
            end
        end)
        self.Scope:Add(function() if worker and worker~=coroutine.running() then task.cancel(worker) end end)
    end
    return m
end

end
factories["modules/FishingControl"] = function()
--!nonstrict
return function(Base)
    local m=Base.new("FishingControl")
    function m:Start()
        local c=self.Context
        assert(c.actions:Has("startFishing") and c.actions:Has("stopFishing"),"Official fishing controls unavailable")
        local stopProvider=c.actions.providers.stopFishing
        local function stopOfficial()
            task.spawn(function()
                local ok,result=pcall(function() return stopProvider:Invoke({}) end)
                if not ok or result~=true then c.logger:Write("WARNING","FishingControl","Official stop failed") end
            end)
        end
        self.stopOfficial=stopOfficial
        self.requested=true
        local ok,err=c.actions:Run("startFishing",{},function(passed)
            if not passed then
                self.requested=false
                c.manager:Stop(self.Name)
                c.notify:Show("Fishing start failed","warning")
            elseif not self.Enabled then
                stopOfficial()
            end
        end,function(passed) if passed then stopOfficial() end end)
        if not ok then self.requested=false; error(err) end
    end
    function m:Stop()
        if self.requested then
            self.requested=false
            if self.stopOfficial then self.stopOfficial() end
        end
    end
    return m
end

end
factories["modules/FishingMonitor"] = function()
--!nonstrict
return function(Base)
    local m = Base.new("FishingMonitor")
    function m:Start()
        local c = self.Context
        self.startedAt = os.clock()
        self.stoppedAt=nil
        self.catchCount=0
        self.activityCount=0
        self.lastChange = os.clock()
        self.history = {}
        local function changed(record)
            self.lastChange = os.clock()
            self.warned = false
            table.insert(self.history,1,record)
            if #self.history > 100 then table.remove(self.history) end
        end
        self.Scope:Add(c.bus:On("activity",function(record) self.activityCount+=1; changed(record) end))
        self.Scope:Add(c.bus:On("catch",function(record) self.catchCount+=1; changed(record) end))
        local alive = true
        self.Scope:Add(function() alive = false end)
        local worker=task.spawn(function()
            while alive do
                task.wait(c.config.data.performance.monitorInterval)
                if not alive then break end
                if c.state.data.activity ~= "Unknown" and os.clock()-self.lastChange >= c.config.data.fishing.timeout and not self.warned then
                    self.warned = true
                    c.logger:Write("WARNING",self.Name,"Observed activity has not changed")
                    if c.config.data.fishing.notify then c.notify:Show("Fishing activity is unchanged","warning") end
                    if c.config.data.fishing.autoStop then c.manager:Stop(self.Name) end
                end
            end
        end)
        self.Scope:Add(function()
            if worker and worker~=coroutine.running() then task.cancel(worker) end
        end)
    end
    function m:Stop() self.warned = false; self.stoppedAt=os.clock() end
    function m:Elapsed() return self.startedAt and math.floor((self.stoppedAt or os.clock())-self.startedAt) or 0 end
    return m
end

end
factories["modules/GameAutomation"] = function()
--!nonstrict
return function(Base)
    local m=Base.new("GameAutomation")
    function m:Start()
        local c=self.Context
        local cfg=table.clone(c.config.data.automation)
        assert(cfg.spawnTotem or cfg.claimChest or cfg.lochNess,"Select an automation first")
        assert(not cfg.spawnTotem or c.actions:Has("spawnTotem"),"Totem action unavailable")
        assert(not cfg.claimChest or c.actions:Has("claimPirateChest"),"Chest action unavailable")
        assert(not cfg.lochNess or c.actions:Has("lochNess"),"Loch Ness action unavailable")
        local function unchanged()
            for key,value in pairs(cfg) do if c.config.data.automation[key]~=value then return false end end
            return true
        end
        self.Scope:Add(c.bus:On("config",function()
            if not unchanged() then
                c.manager:Stop(self.Name)
                c.notify:Show("Automation settings changed; restart to authorize","warning")
            end
        end))
        local function run(action,payload)
            local ok,err=c.actions:Run(action,payload)
            if not ok then c.notify:Show(err,"warning") end
        end
        self.Scope:Add(c.bus:On("event",function(e)
            if not e.active then return end
            if e.category=="pirateChest" and cfg.claimChest then run("claimPirateChest",{name=e.name}) end
            if e.category=="lochNess" and cfg.lochNess then run("lochNess",{name=e.name}) end
        end))
        local alive=true
        self.Scope:Add(function() alive=false end)
        local worker=task.spawn(function()
            while alive do
                task.wait(cfg.totemInterval)
                if alive and cfg.spawnTotem then run("spawnTotem",{}) end
            end
        end)
        self.Scope:Add(function() if worker and worker~=coroutine.running() then task.cancel(worker) end end)
    end
    return m
end

end
factories["modules/PerformanceMonitor"] = function()
--!nonstrict
return function(Base)
    local m = Base.new("PerformanceMonitor")
    function m:Start()
        local c = self.Context
        local frames, elapsed = 0, 0
        self.sample = nil
        self.Scope:Add(c.runtime.services.RunService.RenderStepped:Connect(function(dt)
            frames += 1
            elapsed += dt
            if elapsed >= c.config.data.performance.updateInterval then
                local ok, memory = pcall(function() return c.runtime.services.Stats:GetTotalMemoryUsageMb() end)
                self.sample = { fps=frames/elapsed, frameMs=elapsed/frames*1000, memory=ok and memory or nil }
                frames, elapsed = 0, 0
            end
        end))
    end
    function m:Stop() self.sample = nil end
    return m
end

end
factories["modules/ShopMonitor"] = function()
--!nonstrict
return function(Base)
    local m=Base.new("ShopMonitor")
    function m:Start()
        local c=self.Context
        local previous={}
        local function index(list)
            local map={}
            for _,item in ipairs(list) do map[item.name]={price=item.price,available=item.available} end
            return map
        end
        previous=index(c.state.data.catalog)
        self.Scope:Add(c.bus:On("state",function(key,list)
            if key~="catalog" then return end
            local next=index(list)
            for name,item in pairs(next) do
                local old=previous[name]
                if old and (old.price~=item.price or old.available~=item.available) then
                    local change={name=name,time=os.time(),price=item.price,available=item.available}
                    c.state:Prepend("priceHistory",change,100)
                    local prefs=c.config.data.shopAlerts
                    if (prefs.price and old.price~=item.price) or (prefs.availability and old.available~=item.available) then
                        c.notify:Show(name.." listing changed","info")
                    end
                end
            end
            previous=next
        end))
    end
    return m
end

end
factories["modules/WebhookManager"] = function()
--!nonstrict
return function(Base)
    local m = Base.new("WebhookManager")
    local function send(c, message)
        local cfg = c.config.data.webhook
        if not cfg.enabled then return false, "Webhook disabled" end
        if not string.match(cfg.url,"^https://[%w%.%-]+[:%d]*/[^%s]+$") then return false, "Valid HTTPS URL required" end
        if c.runtime.capabilities.HTTP ~= "Available" then return false, "HTTP unsupported" end
        local body = c.runtime.services.HttpService:JSONEncode({content="AZVA Fish It: " .. message, allowed_mentions={parse={}}})
        local ok, response = pcall(c.runtime.request,{Url=cfg.url,Method="POST",Headers={["Content-Type"]="application/json"},Body=body})
        if not ok or type(response) ~= "table" then return false, "Request failed" end
        local status = response.StatusCode or response.Status
        if type(status) ~= "number" or status < 200 or status >= 300 then return false, "Endpoint rejected request" end
        return true, "Notification sent"
    end
    function m:Test() return send(self.Context,"Test notification") end
    function m:Session(ending)
        local c=self.Context
        if (self.Enabled or ending) and c.config.data.webhook.categories.session then
            return send(c,ending and "Session ended" or "Session started")
        end
        return false,"Session notifications disabled"
    end
    function m:Start()
        local c = self.Context
        self.lastSent={}
        local function queue(category,message)
            if not self.Enabled or not c.config.data.webhook.enabled then return end
            local now=os.clock()
            if now-(self.lastSent[category] or -math.huge)<c.config.data.notifications.cooldown then return end
            self.lastSent[category]=now
            task.spawn(function()
                if self.Enabled then send(c,message) end
            end)
        end
        self.Scope:Add(c.bus:On("event",function(e)
            if c.config.data.webhook.categories.event and e.active then
                queue("event","Event detected")
            end
        end))
        self.Scope:Add(c.bus:On("log",function(entry)
            local categories = c.config.data.webhook.categories
            if (entry.level == "ERROR" and categories.error) or (entry.level == "WARNING" and categories.warning) then
                queue(entry.level,"Runtime " .. string.lower(entry.level))
            end
        end))
        self.Scope:Add(c.bus:On("activity",function()
            if c.config.data.webhook.categories.activity then queue("activity","Activity updated") end
        end))
        self.Scope:Add(c.bus:On("config",function()
            if c.config.data.webhook.categories.config then queue("config","Configuration updated") end
        end))
    end
    return m
end

end
factories["services/ActionService"] = function()
--!nonstrict
-- Explicit game-owned local action providers. No remote discovery is performed.
local Actions={}
Actions.__index=Actions
local allowed={startFishing=true,stopFishing=true,spawnTotem=true,claimPirateChest=true,lochNess=true,teleport=true,purchase=true,sell=true}
function Actions.new(bus,logger)
    return setmetatable({bus=bus,logger=logger,providers={},busy={},generation=0,closed=false},Actions)
end
function Actions:Register(providers)
    if self.closed or type(providers)~="table" then return false,"Expected action providers" end
    local nextProviders={}
    for name,provider in pairs(providers) do
        if not allowed[name] or typeof(provider)~="Instance" or not provider:IsA("BindableFunction") then
            return false,"Only supported local BindableFunctions may be registered"
        end
        nextProviders[name]=provider
    end
    self.bus:Emit("actionsChanging")
    self.generation+=1
    self.providers=nextProviders
    self.busy={}
    self.bus:Emit("actions")
    return true
end
function Actions:Has(name)
    local p=self.providers[name]
    return not self.closed and p~=nil and p.Parent~=nil
end
function Actions:Run(name,payload,done,onStale)
    if not self:Has(name) then return false,"Official action unavailable" end
    if self.busy[name] then return false,"Action already running" end
    local generation=self.generation
    local provider=self.providers[name]
    self.busy[name]=true
    task.spawn(function()
        local ok,success=pcall(function() return provider:Invoke(payload) end)
        local passed=ok and success==true
        if self.closed or generation~=self.generation then
            if onStale then onStale(passed) end
            return
        end
        self.busy[name]=nil
        self.logger:Write(passed and "SUCCESS" or "WARNING","Actions",name..(passed and " completed" or " failed"))
        self.bus:Emit("actionResult",name,passed)
        if done then done(passed) end
    end)
    return true
end
function Actions:Destroy()
    self.closed=true; self.generation+=1; self.providers={}; self.busy={}
end
return Actions

end
factories["services/ConfigService"] = function()
--!nonstrict
local Config = {}
Config.__index = Config
local pages = { Dashboard=true, Fishing=true, ["Fish Filter"]=true, Events=true, Teleport=true, Shop=true, Visual=true, Webhook=true, Settings=true }
local function copy(v)
    if type(v) ~= "table" then return v end
    local r = {}
    for k, x in pairs(v) do r[k] = copy(x) end
    return r
end
local ranges = {
    ["ui.scale"]={0.65,1.4}, ["ui.transparency"]={0,0.5},
    ["notifications.cooldown"]={0,3600}, ["performance.updateInterval"]={1,30},
    ["performance.monitorInterval"]={1,60}, ["fishing.timeout"]={10,3600},
    ["filter.minSize"]={0,1e9}, ["camera.speed"]={1,100},
    ["camera.sensitivity"]={0.05,2}, ["camera.fov"]={40,110},
    ["automation.totemInterval"]={60,3600},
    ["buy.budget"]={0,1e9},
    ["reminders.seconds"]={5,300},
}
function Config.new(http, defaults, bus)
    return setmetatable({ http=http, defaults=defaults, data=copy(defaults), bus=bus }, Config)
end
function Config:Validate(input)
    if type(input) ~= "table" then return nil, "Expected an object" end
    if input.version and input.version ~= "1.1.0" and input.version ~= "1.0.0" and input.version ~= "0.9.0" then return nil, "Unsupported configuration version" end
    local function merge(base, source, prefix)
        local out = copy(base)
        if type(source) ~= "table" then return out end
        for k, v in pairs(base) do
            local candidate = source[k]
            local path = prefix == "" and k or prefix .. "." .. k
            if path == "favorites" or path == "waypoints" or path == "sell.selected" or path == "buy.selected" then
                local list = {}
                if type(candidate) == "table" then
                    for i, item in ipairs(candidate) do
                        if i > 200 then break end
                        if path=="sell.selected" and i>8 then break end
                        if path=="buy.selected" and i>4 then break end
                        if (path == "favorites" or path == "sell.selected" or path=="buy.selected") and type(item) == "string" then table.insert(list, string.sub(item,1,100))
                        elseif path == "waypoints" and type(item) == "table" and type(item.name) == "string" and type(item.x) == "number" and type(item.y) == "number" and type(item.z) == "number" then
                            if math.abs(item.x)<1e7 and math.abs(item.y)<1e7 and math.abs(item.z)<1e7 then
                                table.insert(list,{name=string.sub(item.name,1,80),x=item.x,y=item.y,z=item.z})
                            end
                        end
                    end
                end
                out[k] = list
            elseif type(v) == "table" then out[k] = merge(v, candidate, path)
            elseif type(candidate) == type(v) then
                if type(v) == "number" then
                    local range = ranges[path]
                    if candidate == candidate and math.abs(candidate) < math.huge then
                        out[k] = range and math.clamp(candidate,range[1],range[2]) or candidate
                    end
                elseif type(v) == "string" then out[k] = string.sub(candidate,1,2048)
                else out[k] = candidate end
            end
        end
        return out
    end
    local result = merge(self.defaults,input,"")
    result.version = "1.1.0"
    if not pages[result.ui.defaultPage] then result.ui.defaultPage = "Dashboard" end
    if result.theme ~= "Purple" and result.theme ~= "Blue" then result.theme = "Purple" end
    if result.language ~= "en" and result.language ~= "id" then result.language = "en" end
    if result.webhook.url ~= "" and not string.match(result.webhook.url, "^https://[%w%.%-]+[:%d]*/[^%s]+$") then
        result.webhook.url = ""; result.webhook.enabled = false
    end
    local validKeys = {}
    for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do validKeys[item.Name] = true end
    for k, key in pairs(result.keybinds) do
        if not validKeys[key] then result.keybinds[k] = self.defaults.keybinds[k] end
    end
    return result
end
function Config:Decode(raw)
    if type(raw) ~= "string" or #raw > 100000 then return false, "Invalid configuration size" end
    local ok, value = pcall(self.http.JSONDecode,self.http,raw)
    if not ok then return false, "Invalid JSON" end
    local result, err = self:Validate(value)
    if not result then return false, err end
    self.data = result
    self.bus:Emit("config")
    return true
end
function Config:Encode(includeSecrets)
    local data = copy(self.data)
    if not includeSecrets then data.webhook.url = ""; data.webhook.enabled = false end
    local ok, raw = pcall(self.http.JSONEncode,self.http,data)
    if not ok then return nil, "JSON encoding failed" end
    return raw
end
function Config:Set(path, value)
    local node = self.data
    local parts = string.split(path, ".")
    for i=1,#parts-1 do if type(node[parts[i]]) ~= "table" then return false end; node=node[parts[i]] end
    if node[parts[#parts]] == nil then return false end
    node[parts[#parts]] = value
    local validated = self:Validate(self.data)
    if validated then self.data = validated end
    self.bus:Emit("config")
    return true
end
function Config:Reset() self.data = copy(self.defaults); self.bus:Emit("config") end
return Config

end
factories["services/DataService"] = function()
--!nonstrict
local Data = {}
Data.__index = Data
local function cleanText(v, fallback)
    return type(v) == "string" and string.sub(v,1,100) or fallback
end
local function finite(v) return type(v) == "number" and v == v and math.abs(v) < 1e12 end
function Data.new(state, bus, logger)
    return setmetatable({ state=state, bus=bus, logger=logger, catchCount=0, eventCount=0 },Data)
end
-- Call only from an authorized game integration. No remote discovery is performed.
function Data:Observe(kind, payload)
    if self.paused then return false,"Monitoring paused" end
    if type(payload) ~= "table" then return false, "Expected table" end
    local record = { time = os.time() }
    if kind == "catch" then
        record.name = cleanText(payload.name,nil)
        if not record.name then return false, "Catch name required" end
        record.rarity = cleanText(payload.rarity,"Unknown")
        record.mutation = cleanText(payload.mutation,"None")
        record.size = finite(payload.size) and payload.size >= 0 and payload.size or nil
        record.collection = cleanText(payload.collection,"")
        self.catchCount += 1
        local key=string.lower(record.name)
        self.state.data.collectionSeen[key]=(self.state.data.collectionSeen[key] or 0)+1
        if record.size then
            local range=self.state.data.sizeRanges[key] or {min=record.size,max=record.size}
            range.min=math.min(range.min,record.size); range.max=math.max(range.max,record.size)
            self.state.data.sizeRanges[key]=range
        end
        self.state:Prepend("catches",record)
        self.bus:Emit("catch",record)
    elseif kind == "activity" then
        record.name = cleanText(payload.name,nil)
        if not record.name then return false, "Activity name required" end
        if self.state.data.activity ~= record.name then
            self.state:Change("activity",record.name)
            self.state:Change("activityAt",os.clock())
            self.bus:Emit("activity",record)
        end
    elseif kind == "event" then
        record.name = cleanText(payload.name,nil)
        if not record.name or type(payload.active) ~= "boolean" then return false, "Event name and active required" end
        record.active = payload.active
        record.category = cleanText(payload.category,"special")
        record.endsAt = finite(payload.endsAt) and payload.endsAt or nil
        local active = table.clone(self.state.data.activeEvents)
        local changed = (active[record.name] ~= nil) ~= record.active
        if record.active then active[record.name] = record else active[record.name] = nil end
        self.state:Change("activeEvents",active)
        if changed then
            if record.active then self.eventCount += 1 end
            self.state:Prepend("events",record)
            self.bus:Emit("event",record)
        end
    elseif kind == "purchase" then
        record.name=cleanText(payload.name,nil)
        if not record.name then return false,"Purchase name required" end
        record.price=finite(payload.price) and math.max(0,payload.price) or nil
        self.state:Prepend("purchases",record,100)
    elseif kind == "merchant" then
        record.name=cleanText(payload.name,nil)
        if not record.name or type(payload.active)~="boolean" then return false,"Merchant name and active required" end
        record.active=payload.active
        self.state:Change("merchant",record)
    elseif kind == "rarityOrder" then
        local list,seen={},{}
        for i,name in ipairs(payload) do
            if i>30 then break end
            if type(name)~="string" or name=="" then return false,"Invalid rarity order" end
            name=string.sub(name,1,100)
            if seen[name] then return false,"Invalid rarity order" end
            seen[name]=true
            table.insert(list,name)
        end
        if table.concat(list,"|")~=table.concat(self.state.data.rarityOrder,"|") then self.state:Change("rarityOrder",list) end
    elseif kind == "locations" then
        local list={}
        for i,item in ipairs(payload) do
            if i>200 then break end
            if type(item)=="table" and type(item.name)=="string" and finite(item.x) and finite(item.y) and finite(item.z)
                and math.abs(item.x)<1e7 and math.abs(item.y)<1e7 and math.abs(item.z)<1e7 then
                table.insert(list,{name=cleanText(item.name,"Location"),x=item.x,y=item.y,z=item.z})
            end
        end
        self.state:Change("locations",list)
    elseif kind == "inventory" or kind == "catalog" or kind == "fishCatalog" then
        local list = {}
        for i, item in ipairs(payload) do
            if i > 500 then break end
            if type(item) == "table" and type(item.name) == "string" then
                local available = nil
                if type(item.available) == "boolean" then available = item.available end
                table.insert(list,{ name=cleanText(item.name,""), category=cleanText(item.category,"Unknown"),
                    rarity=cleanText(item.rarity,"Unknown"),
                    collection=cleanText(item.collection,""),
                    currency=cleanText(item.currency,"Unknown"),
                    quantity=finite(item.quantity) and math.max(0,item.quantity) or nil,
                    price=finite(item.price) and math.max(0,item.price) or nil,
                    description=cleanText(item.description,""), available=available })
            end
        end
        self.state:Change(kind,list)
        if kind == "inventory" then self.state:Prepend("inventoryHistory",{time=record.time, count=#list},100) end
    else return false, "Unsupported observation" end
    return true
end
return Data

end
factories["services/GameDetector"] = function()
--!strict
local Detector = {}
function Detector.detect(): string
    local ok, name = pcall(function() return game.Name end)
    if ok and string.lower(name) == "fish it" then return "Fish It (name match)" end
    return "Unverified"
end
return Detector

end
factories["services/InputService"] = function()
--!nonstrict
local Input = {}
function Input.bind(service,config,scope,actions)
    scope:Add(service.InputBegan:Connect(function(key,processed)
        if processed or service:GetFocusedTextBox() then return end
        local binds = config.data.keybinds
        for name, action in pairs(actions) do
            if key.KeyCode.Name == binds[name] then action() end
        end
    end))
end
return Input

end
factories["services/LibraryService"] = function()
--!nonstrict
local Library={}
Library.__index=Library
function Library.new(config) return setmetatable({config=config},Library) end
function Library:FindFavorite(name)
    for i,v in ipairs(self.config.data.favorites) do if string.lower(v)==string.lower(name) then return i end end
end
function Library:AddFavorite(name)
    name=string.sub(name,1,100)
    if name=="" or self:FindFavorite(name) or #self.config.data.favorites>=200 then return false end
    table.insert(self.config.data.favorites,name)
    return true
end
function Library:RemoveFavorite(name)
    local i=self:FindFavorite(name)
    if not i then return false end
    table.remove(self.config.data.favorites,i)
    return true
end
function Library:Matches(e)
    local cfg=self.config.data.filter
    local function has(a,b) return string.find(string.lower(a or ""),string.lower(b),1,true)~=nil end
    return (not cfg.favoritesOnly or self:FindFavorite(e.name)~=nil)
        and has(e.name,cfg.name) and has(e.rarity,cfg.rarity) and has(e.mutation,cfg.mutation)
        and has(e.collection,cfg.collection) and (e.size or 0)>=cfg.minSize
end
return Library

end
factories["services/NotificationService"] = function()
--!nonstrict
local Notify = {}
Notify.__index = Notify
function Notify.new(config,bus)
    return setmetatable({config=config,bus=bus},Notify)
end
function Notify:Show(message,level)
    if self.config.data.notifications.enabled then self.bus:Emit("toast",message,level or "info") end
end
return Notify

end
factories["services/RuntimeCapabilities"] = function()
--!nonstrict
local Runtime = {}
function Runtime.detect()
    local env = {}
    if type(getgenv) == "function" then
        local ok, result = pcall(getgenv)
        if ok and type(result) == "table" then env = result end
    end
    local caps = {}
    local services = {}
    for _, name in ipairs({"Players","HttpService","UserInputService","ContextActionService","RunService","TweenService","TextService","Stats","Workspace"}) do
        local ok, value = pcall(game.GetService, game, name)
        caps[name] = ok and value and "Available" or "Error"
        if ok then services[name] = value end
    end
    local function find(name)
        return env[name] or (getfenv and getfenv(0)[name])
    end
    local read, write = find("readfile"), find("writefile")
    local request = find("request") or find("http_request")
    local synEnv = env.syn
    if not request and type(synEnv) == "table" then request = synEnv.request end
    local player = services.Players and services.Players.LocalPlayer
    caps.UI = player and player:FindFirstChildOfClass("PlayerGui") and "Available" or "Unavailable"
    caps.JSON = services.HttpService and "Available" or "Unavailable"
    caps.Input = services.UserInputService and "Available" or "Unavailable"
    caps.File = type(read) == "function" and type(write) == "function" and "Available" or "Unsupported"
    caps.HTTP = type(request) == "function" and "Available" or "Unsupported"
    return { capabilities = caps, services = services, read = read, write = write, request = request, player = player }
end
return Runtime

end
factories["services/SalePlanner"] = function()
--!nonstrict
local Planner={}
function Planner.plan(inventory,selected,favorites,protectedRarity,order)
    local ranks={}
    for i,name in ipairs(order or {}) do ranks[name]=i end
    local wanted,protected={},{}
    for _,name in ipairs(selected) do wanted[string.lower(name)]=true end
    for _,name in ipairs(favorites) do protected[string.lower(name)]=true end
    local threshold=ranks[protectedRarity]
    if not threshold then return {} end
    local counts={}
    for _,item in ipairs(inventory) do
        local key=string.lower(item.name or "")
        counts[key]=(counts[key] or 0)+1
    end
    local result={}
    for _,item in ipairs(inventory) do
        local key=string.lower(item.name or "")
        local rank=ranks[item.rarity or ""]
        local qty=item.quantity
        -- Unknown rarity and quantities are never eligible.
        if counts[key]==1 and wanted[key] and not protected[key] and rank and rank<threshold and type(qty)=="number" and qty>=1 then
            table.insert(result,{name=item.name,quantity=math.floor(qty),rarity=item.rarity})
        end
    end
    table.sort(result,function(a,b) return a.name<b.name end)
    return result
end
function Planner.signature(plan)
    local parts={}
    for _,item in ipairs(plan) do table.insert(parts,item.name..":"..item.quantity..":"..item.rarity) end
    return table.concat(parts,"|")
end
return Planner

end
factories["services/StorageService"] = function()
--!nonstrict
local Storage = {}
Storage.__index = Storage
function Storage.new(runtime, config, logger)
    return setmetatable({ runtime = runtime, config = config, logger = logger, path = "AZVA_Fish_It.json", memory = nil }, Storage)
end
function Storage:Export() return self.config:Encode(true) end
function Storage:Import(raw) return self.config:Decode(raw) end
function Storage:Save()
    local raw, err = self:Export()
    if not raw then return false, err end
    self.memory = raw
    if self.runtime.capabilities.File ~= "Available" then
        self.logger:Write("WARNING", "Storage", "Saved in memory for this session")
        return true, "Session only"
    end
    local ok, failure = pcall(self.runtime.write, self.path, raw)
    if not ok then self.logger:Write("ERROR", "Storage", "File write failed"); return false, "File write failed" end
    self.logger:Write("SUCCESS", "Storage", "Configuration saved")
    return true, "Saved"
end
function Storage:Load()
    local raw = self.memory
    if self.runtime.capabilities.File == "Available" then
        local ok, result = pcall(self.runtime.read, self.path)
        if ok then raw = result end
    end
    if not raw then return false, "No saved configuration" end
    local ok, err = self:Import(raw)
    self.logger:Write(ok and "SUCCESS" or "WARNING", "Storage", ok and "Configuration loaded" or "Invalid configuration ignored")
    return ok, err
end
return Storage

end
factories["services/WaypointService"] = function()
--!nonstrict
local Waypoints={}
Waypoints.__index=Waypoints
function Waypoints.new(config,runtime,state)
    return setmetatable({config=config,runtime=runtime,state=state},Waypoints)
end
function Waypoints:Position()
    local p=self.runtime.player
    local root=p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    return root and root:IsA("BasePart") and root.Position or nil
end
function Waypoints:Add(name)
    local p=self:Position()
    if not p or #self.config.data.waypoints>=200 then return false end
    table.insert(self.config.data.waypoints,{name=string.sub(name~="" and name or "Waypoint",1,80),x=p.X,y=p.Y,z=p.Z})
    table.insert(self.state.data.locationHistory,1,string.format("%.1f, %.1f, %.1f",p.X,p.Y,p.Z))
    if #self.state.data.locationHistory>100 then table.remove(self.state.data.locationHistory) end
    return true
end
function Waypoints:Rename(index,name)
    local w=self.config.data.waypoints[index]
    if not w or name=="" then return false end
    w.name=string.sub(name,1,80)
    return true
end
function Waypoints:Delete(index)
    if not self.config.data.waypoints[index] then return false end
    table.remove(self.config.data.waypoints,index)
    return true
end
return Waypoints

end
factories["ui/Components"] = function()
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

end
factories["ui/MainWindow"] = function()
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

end
factories["ui/Modal"] = function()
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

end
factories["ui/Notifications"] = function()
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

end
factories["ui/PageKit"] = function()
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

end
factories["ui/Pages/Dashboard"] = function()
--!nonstrict
return function(k)
    local c=k.c
    local hero=k.ui:New("Frame",{BackgroundColor3=k.ui.t.primary,Size=UDim2.new(1,0,0,88)},k.body)
    k.ui:Round(hero,14); k.ui:Pad(hero,14)
    k.ui:New("UIGradient",{Color=ColorSequence.new(k.ui.t.primary,k.ui.t.bg),Rotation=12},hero)
    k.ui:Label(hero,"AZVA  /  FISH IT",21,k.ui.t.text,true)
    local tag=k.ui:Label(hero,"UTILITY HUB     •     CLIENT SESSION",11,k.ui.t.text,true)
    tag.Position=UDim2.fromOffset(0,32)
    k:Intro("Dashboard","Live session overview  /  AZVA Fish It")
    local overview=k:Section("Session overview")
    local grid=k.ui:New("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,k.narrow and 234 or 150)},overview)
    k.ui:New("UIGridLayout",{CellSize=UDim2.new(k.narrow and 1/2 or 1/3,-6,0,70),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder},grid)
    local cards={
        {"Runtime",function() return c.runtime.capabilities.UI end},
        {"Game",function() return c.gameStatus end},
        {"Session",function() local s=math.floor(os.clock()-c.started); return string.format("%02d:%02d:%02d",s/3600,s/60%60,s%60) end},
        {"Active modules",function() return tostring(c.manager:Count()) end},
        {"Catch events",function() return tostring(c.data.catchCount) end},
        {"Detected events",function() return tostring(c.data.eventCount) end},
    }
    for i,entry in ipairs(cards) do
        local f=k.ui:Card(grid); f.LayoutOrder=i; k.ui:Pad(f,8); k.ui:List(f,false,1)
        k.ui:Label(f,entry[1],11,k.ui.t.muted)
        local l=k.ui:Label(f,entry[2](),15,k.ui.t.text,true); l.TextTruncate=Enum.TextTruncate.AtEnd
        table.insert(k.bindings,function() l.Text=entry[2]() end)
    end
    local quick=k:Section("Quick actions")
    local row=k:Row(quick)
    for _,name in ipairs({"Fishing","Fish Filter","Events","Settings"}) do k:Button(row,name,function() c.navigate(name) end) end
    local row2=k:Row(quick)
    k:Button(row2,"Stop all",function() c.stopAll() end)
    k:Button(row2,"Reload UI",function() c.reload() end)
    local status=k:Section("System status")
    for name,value in pairs(c.runtime.capabilities) do k:Text(status,name .. "  ·  " .. value) end
    k:Bind(status,function() return "Errors  ·  " .. c.logger.errors end)
    local log=k:Section("Recent activity")
    k:ListRecords(log,function()
        local out={}
        for i,e in ipairs(c.logger.entries) do
            if i>12 then break end
            table.insert(out,os.date("%H:%M:%S",e.time) .. "  [" .. e.level .. "]  " .. e.source .. "  ·  " .. e.message)
        end
        return out
    end,"No activity recorded.")
    k:Button(log,"Clear log",function() c.logger:Clear() end)
    k:Button(log,"Open console",function() c.console() end)
end

end
factories["ui/Pages/Events"] = function()
--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Events","Monitor observed events and configure local reminders.")
    local s=k:Section("Event monitor")
    k:Module(s,"EventMonitor")
    k:Toggle(s,"Event notifications","notifications.eventAlerts")
    k:Slider(s,"Alert cooldown (s)","notifications.cooldown",0,300,5)
    k:Toggle(s,"End-of-event reminders","reminders.enabled")
    k:Slider(s,"Reminder before end (s)","reminders.seconds",5,300,5)
    local prefs=k:Section("Event reminders")
    for key,title in pairs({pirateChest="Pirate Chest",lochNess="Loch Ness",totem="Totem events",weather="Weather events",special="Special events"}) do
        k:Toggle(prefs,title,"events."..key)
    end
    local auto=k:Section("Official event automation")
    local providers={spawnTotem="spawnTotem",claimChest="claimPirateChest",lochNess="lochNess"}
    for key,title in pairs({spawnTotem="Spawn totem",claimChest="Claim pirate chest",lochNess="Loch Ness event"}) do
        k:Toggle(auto,title,"automation."..key)
        k:Text(auto,title.."  ·  "..(c.actions:Has(providers[key]) and "Available" or "Unsupported"))
    end
    k:Slider(auto,"Totem interval (s)","automation.totemInterval",60,3600,30)
    k:Bind(auto,function() return "Automation  ·  "..(c.manager.modules.GameAutomation.Enabled and "Running" or "Stopped") end)
    k:Button(k:Row(auto),"Enable automation",function()
        local cfg=c.config.data.automation
        if not (cfg.spawnTotem or cfg.claimChest or cfg.lochNess) then c.notify:Show("Select an action first","warning"); return end
        for key,action in pairs(providers) do
            if cfg[key] and not c.actions:Has(action) then c.notify:Show("Selected action unavailable","warning"); return end
        end
        c.confirm("Enable automation","Authorize the selected game actions for this session? Totems use the configured interval and may consume game resources. Event actions run when detected.",function()
            c.manager:Start("GameAutomation"); c.refresh()
        end)
    end,true)
    k:Button(k:Row(auto),"Stop automation",function() c.manager:Stop("GameAutomation"); c.refresh() end)
    k:ListRecords(s,function()
        local out={}
        for _,e in pairs(c.state.data.activeEvents) do
            table.insert(out,e.name .. "  ·  Active" .. (e.endsAt and ("  ·  " .. math.max(0,e.endsAt-os.time()) .. "s") or ""))
        end
        return out
    end,"No active events observed.")
    local h=k:Section("Event history")
    k:ListRecords(h,function()
        local out={}
        for i,e in ipairs(c.state.data.events) do
            if i>25 then break end
            table.insert(out,os.date("%H:%M:%S",e.time) .. "  ·  " .. e.name .. (e.active and " started" or " ended"))
        end
        return out
    end,"No events recorded.")
    k:Text(h,"Automation requires explicitly registered game-owned actions.")
end

end
factories["ui/Pages/FishFilter"] = function()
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

end
factories["ui/Pages/Fishing"] = function()
--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Fishing","Observe authorized fishing activity and session changes.")
    local s=k:Section("Fishing monitor")
    local controls=k:Section("Official fishing controls")
    k:Bind(controls,function()
        return c.actions:Has("startFishing") and c.actions:Has("stopFishing") and "Official controls available." or "Unsupported · Game-owned fishing controls required."
    end)
    local controlRow=k:Row(controls)
    k:Button(controlRow,"Start fishing",function()
        if not c.actions:Has("startFishing") or not c.actions:Has("stopFishing") then c.notify:Show("Official controls unavailable","warning"); return end
        c.confirm("Start fishing","Start the game's authorized fishing mode for this session?",function()
            c.manager:Start("FishingControl"); c.refresh()
        end)
    end,true)
    k:Button(controlRow,"Stop fishing",function() c.manager:Stop("FishingControl"); c.refresh() end)
    k:Bind(controls,function() return "Control  ·  "..(c.manager.modules.FishingControl.Enabled and "Running" or "Stopped") end)
    k:Module(s,"FishingMonitor")
    k:Bind(s,function()
        local m=c.manager.modules.FishingMonitor
        return "Status  ·  " .. (m.Enabled and "Monitoring" or "Stopped") .. "\nActivity  ·  " .. c.state.data.activity ..
            "\nSession timer  ·  " .. m:Elapsed() .. "s\nCatch events  ·  " .. c.data.catchCount ..
            "\nLast activity  ·  " .. (c.state.data.activityAt and (math.floor(os.clock()-c.state.data.activityAt).."s ago") or "Unavailable")
    end)
    local perf=k:Section("Session performance")
    k:Bind(perf,function()
        local m=c.manager.modules.FishingMonitor
        local elapsed=m:Elapsed()
        return "Observed catches  ·  "..(m.catchCount or 0).."\nActivity changes  ·  "..(m.activityCount or 0)..
            "\nCatches per minute  ·  "..(elapsed>0 and string.format("%.1f",(m.catchCount or 0)*60/elapsed) or "—")
    end)
    local p=k:Section("Monitoring preset")
    local presets=c.presets
    k:Select(p,"Preset",{"Default","Casual","Performance","Custom"},c.config.data.fishing.preset,function(v)
        c.config:Set("fishing.preset",v)
        if presets[v] then
            c.config:Set("fishing.timeout",presets[v].timeout); c.config:Set("performance.monitorInterval",presets[v].interval)
        end
    end)
    k.ui:Slider(p,"Stuck timeout (s)",c.config.data.fishing.timeout,10,300,5,function(v)
        c.config:Set("fishing.timeout",v); c.config:Set("fishing.preset","Custom")
    end)
    k:Slider(p,"Detection interval (s)","performance.monitorInterval",1,30,1)
    k:Toggle(p,"Notify when activity is unchanged","fishing.notify")
    k:Toggle(p,"Stop monitor when stuck","fishing.autoStop")
    local h=k:Section("Activity history")
    k:ListRecords(h,function()
        local out={}
        for i,e in ipairs(c.manager.modules.FishingMonitor.history or {}) do
            if i>15 then break end
            table.insert(out,os.date("%H:%M:%S",e.time) .. "  ·  " .. (e.name or "Activity"))
        end
        return out
    end,"No observed activity yet.")
    k:Text(h,"Instant Fishing Perfect, Stable Result and Blatant Mode · Unsupported. Result manipulation is excluded.")
end

end
factories["ui/Pages/Settings"] = function()
--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Settings","Configure the interface, controls and local storage.")
    local g=k:Section("General")
    k:Select(g,"Theme",{"Purple","Blue"},c.config.data.theme,function(v) c.config:Set("theme",v); c.reload() end)
    k:Select(g,"Default page",{"Dashboard","Fishing","Fish Filter","Events","Teleport","Shop","Visual","Webhook","Settings"},c.config.data.ui.defaultPage,function(v) c.config:Set("ui.defaultPage",v) end)
    k:Toggle(g,"Open on startup","ui.startup")
    k:Select(g,"Language",{"English","Bahasa Indonesia"},c.config.data.language=="id" and "Bahasa Indonesia" or "English",function(v)
        c.config:Set("language",v=="English" and "en" or "id"); c.reload()
    end)
    local ui=k:Section("Interface")
    k:Slider(ui,"UI scale","ui.scale",0.65,1.4,0.05)
    k:Slider(ui,"Window transparency","ui.transparency",0,0.5,0.05)
    k:Toggle(ui,"Collapsed sidebar","ui.sidebarCollapsed",function() c.refresh() end)
    k:Toggle(ui,"Compact spacing","ui.compact",function() c.refresh() end)
    k:Toggle(ui,"Animations","ui.animations")
    k:Select(ui,"Notification position",{"BottomRight","TopRight"},c.config.data.ui.notificationPosition,function(v) c.config:Set("ui.notificationPosition",v) end)
    local keys=k:Section("Keybinds")
    for key,title in pairs({toggleUI="Toggle UI",emergencyClose="Emergency close",dashboard="Quick dashboard",stopAll="Stop all modules"}) do
        k:Text(keys,title)
        k:Select(keys,"Key",{"RightShift","LeftShift","End","F1","F2","F3","F4","F5","F6","F7","F8","Home","Insert"},c.config.data.keybinds[key],function(v) c.config:Set("keybinds." .. key,v) end)
    end
    local n=k:Section("Notifications")
    k:Toggle(n,"Enable notifications","notifications.enabled")
    k:Toggle(n,"Notification sound","notifications.sound")
    k:Toggle(n,"Error alerts","notifications.errorAlerts")
    k.ui:Toggle(n,"Webhook alerts",c.config.data.webhook.enabled,c.setWebhook)
    local perf=k:Section("Performance")
    k:Slider(perf,"Update interval (s)","performance.updateInterval",1,30,1)
    k:Slider(perf,"Monitoring frequency (s)","performance.monitorInterval",1,60,1)
    k:Toggle(perf,"Debug logging","performance.debug",function(v) c.logger.debug=v end)
    local storage=k:Section("Configuration")
    local row=k:Row(storage)
    k:Button(row,"Save",function()
        local ok,msg=c.storage:Save(); c.notify:Show(msg or (ok and "Saved" or "Failed"),ok and "success" or "warning")
    end,true)
    k:Button(row,"Load",function()
        local ok,msg=c.storage:Load(); c.notify:Show(ok and "Configuration loaded" or (msg or "Load failed"),ok and "success" or "warning")
        if ok then c.applyConfig() end
    end)
    k:Button(row,"Reset",function()
        c.confirm("Reset configuration","Restore default settings and clear saved favorites and waypoints in memory?",function()
            c.config:Reset(); c.applyConfig()
        end)
    end)
    local row2=k:Row(storage)
    k:Button(row2,"Export",function()
        local raw=c.config:Encode(false)
        if raw then c.edit("Export configuration",raw,function() end,true) end
    end)
    k:Button(row2,"Import",function()
        c.edit("Import JSON","",function(raw)
            local ok,err=c.config:Decode(raw)
            if ok then c.applyConfig() else c.notify:Show(err or "Invalid configuration","warning") end
        end)
    end)
    local emergency=k:Section("Emergency")
    k:Button(k:Row(emergency),"Stop all modules",function()
        c.confirm("Stop all modules","Stop monitors and restore local camera state?",function() c.stopAll() end)
    end)
end

end
factories["ui/Pages/Shop"] = function()
--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Shop","Inspect inventory, merchant listings and available catalog data.")
    local function items(key)
        local out={}
        for _,item in ipairs(c.state.data[key]) do
            table.insert(out,item.name .. "  ·  " .. item.category .. "  ·  " ..
                (key=="inventory" and ("Qty " .. tostring(item.quantity or "—")) or ("Price " .. tostring(item.price or "—"))) ..
                (item.available~=nil and (item.available and "  ·  Available" or "  ·  Unavailable") or "") ..
                (item.description~="" and ("  ·  " .. item.description) or ""))
            if #out>=50 then break end
        end
        return out
    end
    local inv=k:Section("Inventory")
    k:ListRecords(inv,function() return items("inventory") end,"No authorized inventory data available.")
    local cat=k:Section("Merchant catalog")
    k:Bind(cat,function()
        local m=c.state.data.merchant
        return m and (m.name .. (m.active and "  ·  Active" or "  ·  Inactive")) or "Merchant status unavailable."
    end)
    k:ListRecords(cat,function() return items("catalog") end,"No authorized catalog or merchant data available.")
    k:Module(cat,"ShopMonitor")
    k:Toggle(cat,"Price alerts","shopAlerts.price")
    k:Toggle(cat,"Availability alerts","shopAlerts.availability")
    local purchase=k:Section("Official purchase")
    local itemName=k.ui:Input(purchase,"Exact catalog item name","",function() end)
    k:Button(k:Row(purchase),"Review purchase",function()
        if not c.actions:Has("purchase") then c.notify:Show("Official purchase unavailable","warning"); return end
        local name=itemName.Text
        local found
        for _,item in ipairs(c.state.data.catalog) do if item.name==name and item.available==true and item.price and item.currency=="Game" then found=item; break end end
        if not found then c.notify:Show("Available game-currency listing required","warning"); return end
        local price=found.price
        c.confirm("Confirm purchase","Purchase "..name.." at the observed price of "..price.."? The game must verify the price.",function()
            local valid=false
            for _,item in ipairs(c.state.data.catalog) do
                if item.name==name and item.available==true and item.price==price and item.currency=="Game" then valid=true; break end
            end
            if not valid then c.notify:Show("Listing changed; review again","warning"); return end
            local ok,err=c.actions:Run("purchase",{name=name,expectedPrice=price,expectedCurrency="Game"},function(passed)
                c.notify:Show(passed and "Purchase completed" or "Purchase failed",passed and "success" or "warning")
            end)
            if not ok then c.notify:Show(err,"warning") end
        end)
    end)
    k:Text(purchase,c.actions:Has("purchase") and "Official purchase available." or "Unsupported · Game-owned purchase action required.")
    local buy=k:Section("Protected weather and charm auto buy")
    local buyName=k.ui:Input(buy,"Exact weather or charm name","",function() end)
    local buyRow=k:Row(buy)
    k:Button(buyRow,"Add item",function()
        c.manager:Stop("AutoBuy")
        local list=c.config.data.buy.selected
        if buyName.Text~="" and #list<4 and not table.find(list,buyName.Text) then table.insert(list,string.sub(buyName.Text,1,100)); c.refresh() end
    end)
    k:Button(buyRow,"Remove item",function()
        c.manager:Stop("AutoBuy")
        local i=table.find(c.config.data.buy.selected,buyName.Text)
        if i then table.remove(c.config.data.buy.selected,i); c.refresh() end
    end)
    k:Bind(buy,function() return "Selected  ·  "..(#c.config.data.buy.selected>0 and table.concat(c.config.data.buy.selected,", ") or "None") end)
    k:Text(buy,"Session budget in game currency")
    local budget=k.ui:Input(buy,"Budget",tostring(c.config.data.buy.budget),function(v)
        local n=tonumber(v)
        if n and n>=0 and n<=1e9 then c.manager:Stop("AutoBuy"); c.config:Set("buy.budget",n) end
    end)
    k:Bind(buy,function() return "Auto buy  ·  "..(c.manager.modules.AutoBuy.Enabled and "Running" or "Stopped")..
        "  /  Spent "..tostring(c.manager.modules.AutoBuy.spent or 0) end)
    local buyControls=k:Row(buy)
    k:Button(buyControls,"Enable auto buy",function()
        local cfg=c.config.data.buy
        if not c.actions:Has("purchase") or #cfg.selected==0 or cfg.budget<=0 then
            c.notify:Show("Purchase provider, items and budget required","warning"); return
        end
        c.confirm("Authorize auto buy","Buy each selected weather/charm item at most once this session: "..
            table.concat(cfg.selected,", ")..". Maximum total game currency: "..cfg.budget..".",function()
            c.manager:Start("AutoBuy"); c.refresh()
        end)
    end,true)
    k:Button(buyControls,"Stop auto buy",function() c.manager:Stop("AutoBuy"); c.refresh() end)
    for _,category in ipairs({"Weather","Charm"}) do
        local panel=k:Section(category .. " catalog")
        k:ListRecords(panel,function()
            local out={}
            for _,item in ipairs(c.state.data.catalog) do
                if string.find(string.lower(item.category),string.lower(category),1,true) then
                    table.insert(out,item.name .. "  ·  Price " .. tostring(item.price or "—") ..
                        (item.available==true and "  ·  Available" or item.available==false and "  ·  Unavailable" or ""))
                end
            end
            return out
        end,"No observed listings.")
    end
    local hist=k:Section("Inventory history")
    k:ListRecords(hist,function()
        local out={}
        for _,e in ipairs(c.state.data.inventoryHistory) do table.insert(out,os.date("%H:%M:%S",e.time) .. "  ·  " .. e.count .. " items observed") end
        return out
    end,"No inventory changes recorded.")
    k:Text(hist,"Inventory observations are recorded locally. Purchases and sales require game-owned actions.")
    local prices=k:Section("Price and availability history")
    k:ListRecords(prices,function()
        local out={}
        for _,e in ipairs(c.state.data.priceHistory) do
            table.insert(out,os.date("%H:%M:%S",e.time).." · "..e.name.." / "..tostring(e.price or "—")..
                (e.available==true and " / Available" or e.available==false and " / Unavailable" or ""))
        end
        return out
    end,"No listing changes recorded.")
    local sell=k:Section("Protected auto sell")
    k:Text(sell,c.actions:Has("sell") and "Official sale action available." or "Unsupported · Game-owned sale action required.")
    local selected=k.ui:Input(sell,"Exact item name","",function() end)
    local buttons=k:Row(sell)
    k:Button(buttons,"Add item",function()
        c.manager:Stop("AutoSell")
        local name=string.sub(selected.Text,1,100)
        if name~="" and #c.config.data.sell.selected<8 and not table.find(c.config.data.sell.selected,name) then
            table.insert(c.config.data.sell.selected,name); c.refresh()
        end
    end)
    k:Button(buttons,"Remove item",function()
        c.manager:Stop("AutoSell")
        local i=table.find(c.config.data.sell.selected,selected.Text)
        if i then table.remove(c.config.data.sell.selected,i); c.refresh() end
    end)
    k:Bind(sell,function() return "Selected  ·  "..(#c.config.data.sell.selected>0 and table.concat(c.config.data.sell.selected,", ") or "None") end)
    if #c.state.data.rarityOrder>0 then
        k:Select(sell,"Protect this rarity and above",c.state.data.rarityOrder,c.config.data.sell.protectRarity,function(v)
            c.manager:Stop("AutoSell"); c.config:Set("sell.protectRarity",v)
        end)
    else k:Text(sell,"Official rarity order required before selling.") end
    k:Bind(sell,function()
        local plan=c.salePlanner.plan(c.state.data.inventory,c.config.data.sell.selected,c.config.data.favorites,c.config.data.sell.protectRarity,c.state.data.rarityOrder)
        local out={}
        for _,item in ipairs(plan) do table.insert(out,item.name.." ×"..item.quantity) end
        return "Eligible now  ·  "..(#out>0 and table.concat(out,", ") or "None")
    end)
    k:Bind(sell,function() return "Auto sell  ·  "..(c.manager.modules.AutoSell.Enabled and "Running" or "Stopped") end)
    local sellRow=k:Row(sell)
    k:Button(sellRow,"Enable auto sell",function()
        if not c.actions:Has("sell") or #c.config.data.sell.selected==0 then c.notify:Show("Sale provider and selected items required","warning"); return end
        local cfg=c.config.data.sell
        if not table.find(c.state.data.rarityOrder,cfg.protectRarity) then c.notify:Show("Select an official rarity threshold first","warning"); return end
        c.confirm("Authorize auto sell","For this session, automatically sell eligible quantities of "..table.concat(cfg.selected,", ")..
            ". Favorites and "..cfg.protectRarity.." or higher are protected. This can sell future inventory without another prompt.",function()
            c.manager:Start("AutoSell"); c.refresh()
        end)
    end,true)
    k:Button(sellRow,"Stop auto sell",function() c.manager:Stop("AutoSell"); c.refresh() end)
    local purchases=k:Section("Purchase history")
    k:ListRecords(purchases,function()
        local out={}
        for _,e in ipairs(c.state.data.purchases) do
            table.insert(out,os.date("%H:%M:%S",e.time).."  ·  "..e.name.."  /  "..tostring(e.price or "—"))
        end
        return out
    end,"No purchases observed.")
end

end
factories["ui/Pages/Teleport"] = function()
--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Teleport","Local coordinates and saved navigation waypoints.")
    local s=k:Section("Current position")
    local function position() return c.waypoints:Position() end
    local history=c.state.data.locationHistory
    k:Bind(s,function()
        local p=position()
        return p and string.format("X %.1f   Y %.1f   Z %.1f",p.X,p.Y,p.Z) or "Character position unavailable"
    end)
    local name=k.ui:Input(s,"Waypoint name","",function() end)
    local row=k:Row(s)
    k:Button(row,"Save position",function()
        if not c.waypoints:Add(name.Text) then c.notify:Show("Position unavailable or waypoint limit reached","warning"); return end
        c.refresh()
    end,true)
    local list=k:Section("Saved waypoints")
    for i,w in ipairs(c.config.data.waypoints) do
        local row2=k:Row(list)
        local label=k.ui:Label(row2,string.format("%s  ·  %.1f, %.1f, %.1f",w.name,w.x,w.y,w.z),12)
        label.Size=UDim2.new(1,-150,1,0); label.TextTruncate=Enum.TextTruncate.AtEnd
        k:Button(row2,"Rename",function()
            c.edit("Rename waypoint",w.name,function(v) if c.waypoints:Rename(i,v) then c.refresh() end end)
        end)
        k:Button(row2,"Delete",function()
            c.confirm("Delete waypoint","Remove " .. w.name .. "?",function() c.waypoints:Delete(i); c.refresh() end)
        end)
        k:Button(row2,"Go",function() c.runOfficial("teleport",{name=w.name,x=w.x,y=w.y,z=w.z},"Teleport to "..w.name) end)
    end
    if #c.config.data.waypoints==0 then k:Text(list,"No saved waypoints.") end
    k:Text(list,c.actions:Has("teleport") and "Official teleport available." or "Teleport action · Unsupported. Waypoints provide navigation only.")
    local browser=k:Section("Location browser")
    for _,loc in ipairs(c.state.data.locations) do
        local row3=k:Row(browser)
        k.ui:Label(row3,loc.name,13).Size=UDim2.fromOffset(135,36)
        k:Button(row3,"Save waypoint",function()
            if #c.config.data.waypoints>=200 then c.notify:Show("Waypoint limit reached","warning"); return end
            table.insert(c.config.data.waypoints,{name=loc.name,x=loc.x,y=loc.y,z=loc.z}); c.refresh()
        end)
    end
    if #c.state.data.locations==0 then k:Text(browser,"No authorized locations available.") end
    local h=k:Section("Location history")
    k:ListRecords(h,function() return history end,"No positions saved in this view.")
end

end
factories["ui/Pages/Visual"] = function()
--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Visual","Local camera controls and performance measurements.")
    local cam=k:Section("Camera")
    k:Module(cam,"CameraController")
    k:Text(cam,"Freecam controls  ·  WASD to move, Q/E vertically, hold right mouse to look.")
    k:Slider(cam,"Movement speed","camera.speed",1,100,1)
    k:Slider(cam,"Sensitivity","camera.sensitivity",0.05,2,0.05)
    k:Slider(cam,"Field of view","camera.fov",40,110,1)
    k:Button(k:Row(cam),"Reset camera",function()
        c.manager:Stop("CameraController")
        c.config:Set("camera.fov",70); c.config:Set("camera.speed",24); c.config:Set("camera.sensitivity",0.2)
        c.refresh()
    end)
    local perf=k:Section("Performance")
    k:Module(perf,"PerformanceMonitor")
    k:Bind(perf,function()
        local sample=c.manager.modules.PerformanceMonitor.sample
        return sample and string.format("FPS  %.1f   ·   Frame time  %.2f ms   ·   Memory  %s MB",sample.fps,sample.frameMs,sample.memory and string.format("%.1f",sample.memory) or "—") or "No sample available."
    end)
    local ui=k:Section("Interface appearance")
    k:Slider(ui,"UI scale","ui.scale",0.65,1.4,0.05)
    k:Toggle(ui,"Animations","ui.animations")
end

end
factories["ui/Pages/Webhook"] = function()
--!nonstrict
return function(k)
    local c=k.c
    k:Intro("Webhook","Opt in to delivery of short, non-personal status messages.")
    local s=k:Section("Endpoint")
    local cfg=c.config.data.webhook
    k:Text(s,cfg.url~="" and "Endpoint saved  ·  https://••••••" or "No endpoint configured.")
    local box=k.ui:Input(s,"HTTPS webhook URL","",function() end)
    box.TextTransparency=0
    local row=k:Row(s)
    k:Button(row,"Save endpoint",function()
        local url=box.Text
        if not string.match(url,"^https://[%w%.%-]+[:%d]*/[^%s]+$") then c.notify:Show("Enter a valid HTTPS URL","warning"); return end
        c.config:Set("webhook.url",url); box.Text=""; c.refresh()
    end,true)
    k:Button(row,"Clear",function() c.config:Set("webhook.enabled",false); c.config:Set("webhook.url",""); c.manager:Stop("WebhookManager"); c.refresh() end)
    k.ui:Toggle(s,"Enable webhook delivery",c.config.data.webhook.enabled,c.setWebhook)
    k:Text(s,"HTTP capability  ·  " .. c.runtime.capabilities.HTTP)
    k:Button(k:Row(s),"Send test",function()
        local ok,msg=c.manager.modules.WebhookManager:Test()
        c.notify:Show(msg,ok and "success" or "warning")
    end)
    local types=k:Section("Notification categories")
    for key,title in pairs({session="Session started / ended",event="Event detected",activity="Activity update",error="Error",warning="Runtime warning",config="Configuration updated"}) do
        k:Toggle(types,title,"webhook.categories." .. key)
    end
    k:Text(types,"Messages contain status only. Endpoint credentials are excluded from logs and configuration exports.")
end

end
factories["ui/Sidebar"] = function()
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

end
factories["ui/Theme"] = function()
--!nonstrict
local Theme = {}
local function c(hex) return Color3.fromHex(hex) end
function Theme.get(name)
    return {
        bg=c("09090F"), sidebar=c("10101A"), card=c("171724"), primary=c(name=="Blue" and "4F8CFF" or "8B5CF6"),
        secondary=c("A78BFA"), accent=c("C084FC"), text=c("F5F3FF"), muted=c("9693A8"),
        success=c("22C55E"), warning=c("F59E0B"), error=c("EF4444"), border=c("29263A"),
    }
end
return Theme

end
factories["ui/Topbar"] = function()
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

end
factories["tests/ActionTests"] = function()
--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local log=load("core/Logger").new(bus)
    local actions=load("services/ActionService").new(bus,log)
    local provider=Instance.new("BindableFunction")
    local parent=Instance.new("Folder")
    provider.Parent=parent
    assert(not actions:Has("sell"))
    assert(not actions:Register({unknown=provider}))
    assert(actions:Register({sell=provider}))
    assert(actions:Has("sell"))
    assert(not actions:Run("teleport",{}))
    assert(actions:Register({}))
    assert(not actions:Has("sell"))
    actions:Destroy(); assert(not actions:Register({sell=provider}))
    parent:Destroy(); bus:Destroy()
    return true
end

end
factories["tests/AutomationTests"] = function()
--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local scope=load("core/CleanupManager")
    local base=load("core/ModuleBase")
    local calls={}
    local c={
        bus=bus, salePlanner=load("services/SalePlanner"),
        config={data={
            favorites={"Protected"},
            sell={selected={"Cheap","Protected","Rare"},protectRarity="Rare"},
            buy={selected={"Rain","Charm","Expensive"},budget=25},
            automation={spawnTotem=false,claimChest=true,lochNess=false,totemInterval=300}
        }},
        state={data={
            rarityOrder={"Common","Rare"},
            inventory={{name="Cheap",rarity="Common",quantity=3},{name="Protected",rarity="Common",quantity=4},{name="Rare",rarity="Rare",quantity=2}},
            catalog={{name="Rain",category="Weather",currency="Game",price=10,available=true},
                {name="Charm",category="Charm",currency="Game",price=12,available=true},
                {name="Expensive",category="Weather",currency="Game",price=50,available=true}}
        }},
        notify={Show=function() end},
        actions={busy={},Has=function() return true end}
    }
    function c.actions:Run(name,payload,done)
        table.insert(calls,{name=name,payload=payload})
        if done then done(true) end
        return true
    end
    c.manager={Stop=function() end}
    local function start(id)
        local m=load("modules/"..id)(base)
        m:Init(c); m.Enabled=true; m.Scope=scope.new(); m:Start()
        return m
    end
    local function stop(m) m.Enabled=false; m:Stop(); m.Scope:Clean() end
    local sell=start("AutoSell")
    bus:Emit("state","inventory")
    assert(#calls==1 and calls[1].name=="sell" and #calls[1].payload.items==1)
    assert(calls[1].payload.items[1].name=="Cheap")
    bus:Emit("state","inventory"); assert(#calls==1)
    stop(sell)
    local buy=start("AutoBuy")
    bus:Emit("state","catalog")
    assert(#calls==3 and buy.spent==22)
    bus:Emit("state","catalog"); assert(#calls==3)
    stop(buy)
    local automation=start("GameAutomation")
    bus:Emit("event",{active=true,category="pirateChest",name="Chest"})
    assert(#calls==4 and calls[4].name=="claimPirateChest")
    stop(automation)
    bus:Emit("event",{active=true,category="pirateChest",name="Chest"})
    assert(#calls==4)
    bus:Destroy()
    return true
end

end
factories["tests/ConfigTests"] = function()
--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local http=game:GetService("HttpService")
    local config=load("services/ConfigService").new(http,load("data/DefaultConfig"),bus)
    assert(not config:Decode("{broken"))
    assert(config:Decode('{"version":"0.9.0","ui":{"scale":999}}'))
    assert(config.data.version=="1.1.0" and config.data.ui.scale==1.4)
    assert(not config:Decode('{"version":"99"}'))
    local raw=config:Encode(false)
    assert(raw and config:Decode(raw))
    config:Reset(); assert(config.data.ui.scale==1)
    bus:Destroy()
    return true
end

end
factories["tests/CoreTests"] = function()
--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local seen=0
    local off=bus:On("test",function(v) seen+=v end)
    bus:Emit("test",2); assert(seen==2)
    off(); bus:Emit("test",5); assert(seen==2)
    local scope=load("core/CleanupManager").new()
    local cleaned=0
    scope:Add(function() cleaned+=1 end)
    scope:Clean(); scope:Clean(); assert(cleaned==1)
    local logger=load("core/Logger").new(bus)
    logger:Write("ERROR","Test","Expected test error"); assert(logger.errors==1)
    bus:Destroy()
    return true
end

end
factories["tests/ModuleTests"] = function()
--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local logger=load("core/Logger").new(bus)
    local manager=load("core/ModuleManager").new(load("core/CleanupManager"),logger)
    local m=load("core/ModuleBase").new("Test")
    local count=0
    function m:Start() self.Scope:Add(function() count+=1 end) end
    manager:Register(m,{})
    assert(manager:Start("Test")); assert(not manager:Start("Test"))
    assert(manager:Count()==1)
    manager:StopAll(); assert(not m.Enabled and count==1)
    assert(manager:Start("Test")); manager:Destroy(); assert(count==2)
    bus:Destroy()
    return true
end

end
factories["tests/RunTests"] = function()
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

end
factories["tests/SaleTests"] = function()
--!nonstrict
return function(load)
    local p=load("services/SalePlanner")
    local order={"Common","Rare","Epic"}
    local inventory={
        {name="A",rarity="Common",quantity=3},
        {name="B",rarity="Rare",quantity=2},
        {name="C",rarity="Common",quantity=5},
        {name="D",rarity="Unknown",quantity=1},
        {name="E",rarity="Common",quantity=2},
        {name="e",rarity="Common",quantity=2},
    }
    local selected={"A","B","C","D","E"}
    local plan=p.plan(inventory,selected,{"C"},"Rare",order)
    assert(#plan==1 and plan[1].name=="A" and plan[1].quantity==3)
    assert(#p.plan(inventory,selected,{},"Rare",{})==0)
    assert(#p.plan(inventory,selected,{},"Missing",order)==0)
    return true
end

end
factories["tests/ServiceTests"] = function()
--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local state=load("core/StateManager").new(bus)
    local log=load("core/Logger").new(bus)
    local data=load("services/DataService").new(state,bus,log)
    assert(not data:Observe("catch",{}))
    assert(data:Observe("catch",{name="Test fish",rarity="Rare",size=12}))
    assert(data.catchCount==1 and #state.data.catches==1)
    assert(data:Observe("event",{name="Test event",active=true}))
    assert(data:Observe("event",{name="Test event",active=true}))
    assert(data.eventCount==1)
    assert(data:Observe("event",{name="Test event",active=false}))
    assert(data.eventCount==1 and #state.data.events==2 and not state.data.activeEvents["Test event"])
    assert(data:Observe("catalog",{{name="Item",available=false,price=5}}))
    assert(state.data.catalog[1].available==false)
    local config=load("services/ConfigService").new({},load("data/DefaultConfig"),bus)
    local lib=load("services/LibraryService").new(config)
    assert(lib:AddFavorite("Test fish"))
    assert(not lib:AddFavorite("test fish"))
    config.data.filter.favoritesOnly=true
    assert(lib:Matches(state.data.catches[1]))
    assert(lib:RemoveFavorite("Test fish"))
    assert(not lib:Matches(state.data.catches[1]))
    bus:Destroy()
    return true
end

end
factories["tests/StorageTests"] = function()
--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local logger=load("core/Logger").new(bus)
    local http=game:GetService("HttpService")
    local config=load("services/ConfigService").new(http,load("data/DefaultConfig"),bus)
    local file=nil
    local runtime={capabilities={File="Available"},read=function() return file end,write=function(_,raw) file=raw end}
    local storage=load("services/StorageService").new(runtime,config,logger)
    config:Set("ui.scale",1.2)
    config:Set("webhook.url","https://example.com/hook")
    local exported=assert(config:Encode(false))
    local public=http:JSONDecode(exported)
    assert(public.webhook.url=="" and public.webhook.enabled==false)
    assert(storage:Save())
    config:Reset()
    assert(storage:Load())
    assert(config.data.ui.scale==1.2 and config.data.webhook.url=="https://example.com/hook")
    file="{broken"
    assert(not storage:Load())
    assert(config.data.ui.scale==1.2)
    bus:Destroy()
    return true
end

end
factories["tests/UITests"] = function()
--!nonstrict
return function(app)
    for _,page in ipairs({"Dashboard","Fishing","Fish Filter","Events","Teleport","Shop","Visual","Webhook","Settings"}) do
        assert(app:Navigate(page),"Navigation rejected: "..page)
        local gui=game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("AZVA_Fish_It")
        assert(gui and gui:FindFirstChild("Window"),"Window missing: "..page)
        assert(app:GetDiagnostics().pageRendered,"Page failed: "..page)
    end
    assert(not app:Navigate("Unknown"))
    app:SetVisible(false); app:SetVisible(true)
    app:Navigate("Dashboard")
    return true
end

end
factories["tests/ValidationTests"] = function()
--!nonstrict
return function(load)
    local bus=load("core/EventBus").new()
    local config=load("services/ConfigService").new({},load("data/DefaultConfig"),bus)
    local result=config:Validate({version="0.9.0",ui={scale=999,defaultPage="Missing"},keybinds={toggleUI="InvalidKey"},webhook={url="http://invalid",enabled=true}})
    assert(result.version=="1.1.0" and result.ui.scale==1.4)
    assert(result.ui.defaultPage=="Dashboard" and result.keybinds.toggleUI=="RightShift")
    assert(result.webhook.url=="" and not result.webhook.enabled)
    assert(not config:Validate({version="99"}))
    local old=config:Validate({version="1.0.0",favorites={"Example"}})
    assert(old.version=="1.1.0" and old.favorites[1]=="Example" and old.buy.budget==0)
    bus:Destroy()
    return true
end

end
local function loadModule(id)
    if cache[id] ~= nil then return cache[id] end
    local factory = assert(factories[id], "Unknown module: " .. id)
    local value = factory()
    cache[id] = value
    return value
end
return loadModule("core/Bootstrap").start(loadModule)
