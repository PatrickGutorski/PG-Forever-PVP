local addon,D=...
local U=D.ui
local mid,right,icon,button,rule=U.mid,U.right,U.icon,U.button,U.rule
local floor,fit=math.floor,U.fit

D.teamWidth,D.teamHeight=1062,572
D.compactWidth,D.compactHeight=362,493
function D.teams(c,v)
    local w=v.w
    c:rect(0,0,w,v.h,"bg",-8)
    c:rect(0,0,w,57,"nav")
    fit(c,18,0,w-190,57,v.map,19)
    button(c,w-157,12,108,v.compact and "Full roster" or "Summary",v.toggle,true)
    icon(c,w-41,13,"Close",v.close,"Close")
    local center=floor((w-326)/2)
    for i,s in ipairs(v.sides) do
        local x=center+(i-1)*170
        c:label(x,72,108,26,s.label,16,s.tint)
        right(c,x+109,72,46,26,s.total,17)
        c:label(x,98,156,22,"Avg. rank   "..s.average,13,"dim")
        if not v.compact then
            local left=i==1 and 15 or 712
            local a,b,prev,more=v.slice(i,13)
            fit(c,left+3,71,116,36,s.label,17,s.tint)
            U.pager(c,left+151,74,#s.rows,a,b,prev,more)
            for j=a,b do
                local y,r=114+(j-a)*34,s.rows[j]
                if r.heading then c:card(left,y,334,33,"raised",-5) else rule(c,left,y,334) end
                c:rect(left+8,y+7,4,20,r.color,-3)
                fit(c,left+22,y,240,33,r.name,14,r.own and "accent" or "text")
                right(c,left+270,y,52,33,r.heading and (r.folded and "+" or "–") or (r.rank and "R"..r.rank or "—"),14)
                c:hit(left,y,334,33,r.toggle,r.tip)
            end
            if b<a then mid(c,left,217,334,41,"No matching players",16,"dim") end
        end
    end
    for i,k in ipairs(v.classes) do
        local y=134+(i-1)*38
        if k.selected then c:card(center,y,326,36,"active",-5) else rule(c,center,y,326) end
        mid(c,center,y,51,36,k.left,15,"blue")
        mid(c,center+53,y,220,36,k.label,15)
        mid(c,center+275,y,51,36,k.right,15,"red")
        c:hit(center,y,326,36,k.choose,k.selected and "Clear class filter" or "Filter by class")
    end
    if not v.compact then
        button(c,center,508,157,"Expand all",function() v.foldAll(false) end)
        button(c,center+169,508,157,"Collapse all",function() v.foldAll(true) end)
    end
end

D.editorWidth,D.editorHeight=510,469
function D.editor(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    c:label(18,4,413,46,"Studio Dark   /   Edit HUD",19)
    icon(c,464,11,"Close",v.cancel,"Cancel")
    U.tabs(c,17,56,476,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    button(c,17,106,173,v.map,v.nextMap,false,"Right-click for previous map")
    button(c,199,106,163,v.state,v.nextState,false,"Right-click for previous state")
    button(c,371,106,122,v.grid and "Grid on" or "Grid off",v.toggleGrid,v.grid)
    fit(c,17,146,476,30,"Drag panels to reposition them. Shift-click to adjust by 10.",14,"dim")
    for i,f in ipairs(v.fields) do
        local y=184+(i-1)*42
        rule(c,17,y,476)
        c:label(20,y,196,42,f.label,15)
        c:hit(18,y,198,42,nil,f.tip)
        if f.change then
            icon(c,222,y+6,f.edit and "Minus" or "Left",function() f.change("RightButton") end,f.tip)
            icon(c,461,y+6,f.edit and "Plus" or "Right",function() f.change("LeftButton") end,f.tip)
        end
        fit(c,255,y+5,203,33,f.value,15,f.edit and "accent" or "text","CENTER")
        c:hit(255,y+5,203,33,f.edit and function() f.edit(255,y+5,203,33) end or f.change,f.tip)
    end
    button(c,17,416,134,"Reset layout",v.reset)
    button(c,264,416,106,"Cancel",v.cancel)
    button(c,383,416,110,"Save",v.save,true)
end
if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
