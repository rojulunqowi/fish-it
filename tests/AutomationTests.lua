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
