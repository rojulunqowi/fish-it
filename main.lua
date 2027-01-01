--!strict
local root = script.Parent
local function loadModule(id: string): any
    local node: Instance = root.src
    for part in string.gmatch(id, "[^/]+") do
        node = node:WaitForChild(part)
    end
    return require(node :: ModuleScript)
end
return loadModule("core/Bootstrap").start(loadModule)
