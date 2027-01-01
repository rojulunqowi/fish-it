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
