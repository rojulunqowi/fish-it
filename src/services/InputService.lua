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
