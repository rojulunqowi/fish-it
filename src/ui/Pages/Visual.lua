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
