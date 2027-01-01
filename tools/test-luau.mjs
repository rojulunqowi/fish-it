import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const { LuauState }=await import(process.env.AZVA_LUAU_MODULE || 'luau-web');
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const walk=dir=>fs.readdirSync(path.join(root,dir),{withFileTypes:true}).flatMap(e=>e.isDirectory()?walk(dir+'/'+e.name):e.name.endsWith('.lua')?[dir+'/'+e.name]:[]);
const files=[...walk('src'),...walk('tests'),'main.lua','AZVAMain.lua','dist/AZVA-Fish-It.lua','examples/LoadFromGitHub.lua'];
const state=await LuauState.createAsync();
let failed=0;
for(const file of files) {
  const code=fs.readFileSync(path.join(root,file),'utf8');
  try { state.loadstring(code,file,true); }
  catch(e) { failed++; console.log('COMPILE FAIL',file,String(e)); }
}
console.log('Compiled',files.length,'chunks;',failed,'failures');
const factories=[...walk('src'),...walk('tests')].map(file=>{
  const id=file.startsWith('src/')?file.slice(4,-4):file.slice(0,-4);
  return 'factories['+JSON.stringify(id)+']=function()\n'+fs.readFileSync(path.join(root,file),'utf8')+'\nend';
}).join('\n');
const harness=`local factories,cache={},{}
local Enum={KeyCode={}}
function Enum.KeyCode:GetEnumItems()
    return {{Name="RightShift"},{Name="End"},{Name="F4"},{Name="F8"}}
end
local function load(id)
    if cache[id] ~= nil then return cache[id] end
    local value=assert(factories[id])()
    cache[id]=value
    return value
end
${factories}
for _,name in ipairs({"CoreTests","ModuleTests","ServiceTests","ValidationTests","SaleTests"}) do
    local ok,err=pcall(function() assert(load("tests/"..name)(load)) end)
    if not ok then error(name..": "..tostring(err)) end
end
return "Core, module, service, validation and sale tests PASS"
`;
try { console.log('Runtime:',await state.loadstring(harness,'core-harness',true)()); }
catch(e) { failed++; console.log('RUNTIME FAIL',String(e)); }
const mock=fs.readFileSync(new URL('./mock-roblox.luau',import.meta.url),'utf8');
const uiHarness=mock+`\nlocal factories,cache={},{}
local function load(id)
    if cache[id] ~= nil then return cache[id] end
    local value=assert(factories[id])()
    cache[id]=value
    return value
end
`+factories+`
for _,name in ipairs({"ConfigTests","StorageTests","ActionTests","AutomationTests"}) do assert(load("tests/"..name)(load)) end
do
    local bus=load("core/EventBus").new()
    local actions=load("services/ActionService").new(bus,load("core/Logger").new(bus))
    local parent=Instance.new("Folder")
    local provider=Instance.new("BindableFunction")
    provider.Parent=parent
    provider.OnInvoke=function(payload) return payload.name=="Example" end
    assert(actions:Register({purchase=provider}))
    local saved=task.spawn
    task.spawn=function(fn) fn() end
    local result=false
    assert(actions:Run("purchase",{name="Example"},function(ok) result=ok end))
    assert(result)
    local queued
    task.spawn=function(fn) queued=fn end
    local stale=false
    assert(actions:Run("purchase",{name="Example"},nil,function(ok) stale=ok end))
    actions:Register({})
    queued()
    assert(stale)
    task.spawn=saved
    actions:Destroy(); parent:Destroy(); bus:Destroy()
end
local app=load("core/Bootstrap").start(load)
assert(load("tests/UITests")(app))
assert(app:Observe("catch",{name="Test fish",size=12}))
assert(app:Observe("event",{name="Test event",active=true}))
assert(not app:Observe("invalid",{}))
local function findButton(node,text)
    for _,child in ipairs(node:GetChildren()) do
        if child.ClassName=="TextButton" and child.Text==text then return child end
        local found=findButton(child,text)
        if found then return found end
    end
end
assert(app:Navigate("Fishing"))
local gui=playerGui:FindFirstChild("AZVA_Fish_It")
local toggle=assert(findButton(gui,""))
local before=app:GetDiagnostics().activeModules
toggle.Activated:Fire()
assert(app:GetDiagnostics().activeModules==before+1,"Fishing toggle failed")
toggle.Activated:Fire()
assert(app:GetDiagnostics().activeModules==before,"Fishing stop failed")
local preset=assert(findButton(gui,"Default  ▾"))
preset.Activated:Fire()
local casual=assert(findButton(gui,"Casual"))
casual.Activated:Fire()
assert(app:GetDiagnostics().pageRendered)
-- Verify a navigation button dispatches its callback.
local dashboard=assert(findButton(gui,"◈   Dashboard") or findButton(gui,"◈"))
dashboard.Activated:Fire()
assert(app:GetDiagnostics().pageRendered)
assert(app:GetDiagnostics().errors==0,"Unexpected UI errors")
assert(app:Navigate("Visual"))
local cameraToggle=assert(findButton(gui,""))
local oldType=workspace.CurrentCamera.CameraType
cameraToggle.Activated:Fire()
assert(workspace.CurrentCamera.CameraType==Enum.CameraType.Scriptable)
cameraToggle.Activated:Fire()
assert(workspace.CurrentCamera.CameraType==oldType)
assert(services.ContextActionService.bound==nil)
assert(app:Navigate("Dashboard"))
assert(findButton(gui,"Open console")).Activated:Fire()
assert(findButton(gui,"Error")).Activated:Fire()
assert(findButton(gui,"Close")).Activated:Fire()
app:StopAll()
assert(app:GetDiagnostics().activeModules==0)
app:Destroy()
assert(not playerGui:FindFirstChild("AZVA_Fish_It"))
return "UI pages, navigation, observations and StopAll PASS (simulated Roblox API)"
`;
try { console.log('UI simulation:',await state.loadstring(uiHarness,'ui-harness',true)()); }
catch(e) { failed++; console.log('UI SIMULATION FAIL',String(e)); }
try { console.log('Narrow UI simulation:',await state.loadstring(uiHarness.replace('xyz(1280,720)','xyz(390,844)'),'narrow-ui-harness',true)()); }
catch(e) { failed++; console.log('NARROW UI SIMULATION FAIL',String(e)); }
state.destroy();
if(failed) process.exitCode=1;
