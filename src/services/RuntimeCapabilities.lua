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
