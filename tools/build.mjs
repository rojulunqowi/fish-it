import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const read=p=>fs.readFileSync(path.join(root,p),'utf8').replace(/^\uFEFF/,'');
const walk=dir=>fs.readdirSync(path.join(root,dir),{withFileTypes:true}).flatMap(e=>e.isDirectory()?walk(dir+'/'+e.name):e.name.endsWith('.lua')?[dir+'/'+e.name]:[]);
const sources=[...walk('src'),...walk('tests')];
const id=p=>p.startsWith('src/')?p.slice(4,-4):p.slice(0,-4);
const modules=new Map(sources.map(p=>[id(p),read(p)]));
const factories=[...modules].map(([key,source])=>'factories['+JSON.stringify(key)+'] = function()\n'+source+'\nend').join('\n');
const bundle='-- AZVA Fish It 1.1.0 | generated from modular source\nlocal factories, cache = {}, {}\n'+factories+'\nlocal function loadModule(id)\n    if cache[id] ~= nil then return cache[id] end\n    local factory = assert(factories[id], "Unknown module: " .. id)\n    local value = factory()\n    cache[id] = value\n    return value\nend\nreturn loadModule("core/Bootstrap").start(loadModule)\n';
fs.mkdirSync(path.join(root,'dist'),{recursive:true});
fs.writeFileSync(path.join(root,'dist/AZVA-Fish-It.lua'),bundle);
fs.writeFileSync(path.join(root,'AZVAMain.lua'),bundle);
const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
let ref=0;
function item(cls,name,source,children='') {
  return '<Item class="'+cls+'" referent="RBX'+(++ref)+'"><Properties><string name="Name">'+esc(name)+'</string>'+
    (source===undefined?'':'<ProtectedString name="Source">'+esc(source)+'</ProtectedString>')+
    (cls==='LocalScript'?'<bool name="Disabled">false</bool>':'')+'</Properties>'+children+'</Item>';
}
const tree={};
for(const [key,source] of modules) {
  let n=tree; const parts=key.split('/'); const name=parts.pop();
  for(const part of parts) n=n[part]??={};
  n[name]={source};
}
function renderTree(t) {
  return Object.entries(t).map(([name,v])=>Object.hasOwn(v,'source')?item('ModuleScript',name,v.source):item('Folder',name,undefined,renderTree(v))).join('');
}
const src=item('Folder','src',undefined,renderTree(tree));
const testRunner=`--!nonstrict
local root=script.Parent
local function loadModule(id)
    local node=root.src
    for part in string.gmatch(id,"[^/]+") do node=node:WaitForChild(part) end
    return require(node)
end
for _,result in ipairs(loadModule("tests/RunTests")(loadModule)) do
    print("AZVA_TEST",result.name,result.passed and "PASS" or "FAIL",result.error or "")
    assert(result.passed,result.name.." failed")
end
local app=loadModule("core/Bootstrap").start(loadModule)
assert(app:Observe("catch",{name="Test fish",rarity="Rare",size=12}))
assert(app:Observe("event",{name="Test event",active=true}))
assert(not app:Observe("invalid",{}))
assert(loadModule("tests/UITests")(app))
app:StopAll()
assert(app:GetDiagnostics().activeModules==0)
app:Destroy()
print("AZVA_TEST","Observation and StopAll","PASS")
`;
function place(test) {
  const scripts=item('StarterPlayerScripts','StarterPlayerScripts',undefined,src+item('LocalScript',test?'TestRunner':'AZVA',test?testRunner:read('main.lua')));
  return '<?xml version="1.0" encoding="utf-8"?><roblox version="4"><External>null</External><External>nil</External>'+
    item('Workspace','Workspace')+item('StarterPlayer','StarterPlayer',undefined,scripts)+'</roblox>';
}
fs.writeFileSync(path.join(root,'dist/AZVA-Fish-It.rbxlx'),place(false));
fs.writeFileSync(path.join(root,'dist/AZVA-Fish-It-tests.rbxlx'),place(true));
const scratch=process.argv[2];
if(scratch) fs.writeFileSync(path.resolve(scratch),place(true));
console.log('Built '+modules.size+' modules, standalone Lua and Studio place.');
