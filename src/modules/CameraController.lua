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
