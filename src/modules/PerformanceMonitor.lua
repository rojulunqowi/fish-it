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
