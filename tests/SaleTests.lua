--!nonstrict
return function(load)
    local p=load("services/SalePlanner")
    local order={"Common","Rare","Epic"}
    local inventory={
        {name="A",rarity="Common",quantity=3},
        {name="B",rarity="Rare",quantity=2},
        {name="C",rarity="Common",quantity=5},
        {name="D",rarity="Unknown",quantity=1},
        {name="E",rarity="Common",quantity=2},
        {name="e",rarity="Common",quantity=2},
    }
    local selected={"A","B","C","D","E"}
    local plan=p.plan(inventory,selected,{"C"},"Rare",order)
    assert(#plan==1 and plan[1].name=="A" and plan[1].quantity==3)
    assert(#p.plan(inventory,selected,{},"Rare",{})==0)
    assert(#p.plan(inventory,selected,{},"Missing",order)==0)
    return true
end
