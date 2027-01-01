local _,P=...
local D=P.studio
local U=D.ui
local mid,icon,button,rule=U.mid,U.icon,U.button,U.rule
local floor,fit=math.floor,U.fit

D.teamWidth,D.teamHeight=1062,572
D.compactWidth,D.compactHeight=394,502

-- Mirror both sets of numbers around the center seam. In narrow panels
-- the count and average share a column, with the faction name above the rank label.
function U.teamHeader(c,v,x,y,w,narrow)
    local half,h=floor(w/2),narrow and 66 or 60
    local center=x+half
    for i,side in ipairs(v.sides) do
        local left=i==1
        local edge=left and x or center
        local function inset(distance,width)
            return left and center-distance-width or center+distance
        end
        local align=left and "RIGHT" or "LEFT"
        local count=side.total>0 and side.total or "—"
        c:rect(edge,y,half,h,side.tint,-5,.11)
        c:rect(edge,y,half,2,side.tint,-4)
        local rankY,rankH=y,h
        if narrow then
            fit(c,inset(52,half-62),y+3,half-62,28,side.label,14,side.tint,align)
            mid(c,inset(4,44),y+3,44,28,count,17,side.tint)
            rankY,rankH=y+31,30
        else
            fit(c,inset(212,124),y,124,h,side.label,18,side.tint,align)
            mid(c,inset(162,44),y,44,h,count,21,side.tint)
            c:rect(inset(160,1),y+16,1,h-32,side.tint,-3,.4)
        end
        local rankW=narrow and 48 or 54
        local labelW=narrow and 64 or 68
        local size=narrow and 16 or 18
        local labelOffset=rankW+6
        local iconOffset=labelOffset+labelW+5
        fit(c,inset(3,rankW),rankY,rankW,rankH,side.average,narrow and 20 or 24,"white","CENTER")
        fit(c,inset(labelOffset,labelW),rankY,labelW,rankH,"Avg. rank",narrow and 13 or 14,"sub",align)
        c:icon("AverageRank",inset(iconOffset,size),rankY+floor((rankH-size)/2),size,side.tint)
        local tip=side.label.." average rank|n"..side.rankCount.." of "..side.total.." players with known ranks"
        local width=iconOffset+size+2
        c:hit(inset(0,width),rankY,width,rankH,nil,tip)
    end
end

-- Every view uses the largest class count on either side as its scale.
function U.teamClasses(c,v,x,y,w,step)
    local center=x+floor(w/2)
    local span=floor(w/2)-90
    local size=step>=39 and 16 or 14
    for i,k in ipairs(v.classes) do
        local top=y+(i-1)*step
        if k.selected then
            c:rect(x,top,w,step-1,"active",-5)
            c:rect(x,top,3,step-1,"accent",-3)
        elseif i>1 then rule(c,x,top,w) end
        local function bar(n,left,tint)
            mid(c,left and x+2 or x+w-34,top,32,step,n,size+1,n==0 and "dim" or tint)
            local length=floor(span*(tonumber(n) or 0)/v.peak+.5)
            if length>0 then
                c:rect(left and center-54-length or center+54,top+floor((step-6)/2),length,6,tint,-3)
            end
        end
        bar(k.left,true,"blue")
        bar(k.right,false,"red")
        fit(c,center-52,top,104,step,k.label,size,k.color,"CENTER")
        local tip=k.selected and not v.compact and "Clear class filter" or "Show "..k.label.." players"
        c:hit(x,top,w,step,k.choose,tip)
    end
end

local function roster(c,v,i,x,w)
    local side=v.sides[i]
    local left=i==1
    -- Class markers and names face outward, ranks and fold controls face the center.
    local markerX=left and x+6 or x+w-9
    local nameX=left and x+17 or x+63
    local rankX=left and x+w-58 or x+8
    local a,b,prev,more=v.slice(i,15)
    for j=a,b do
        local y,r=128+(j-a)*26,side.rows[j]
        if r.heading or r.own then c:rect(x,y,w,25,r.own and "active" or "raised",-5) end
        c:rect(markerX,y+5,3,16,r.color,-3)
        fit(c,nameX,y,w-80,26,r.name,14,r.color,left and "LEFT" or "RIGHT")
        local rank=r.rank and "R"..r.rank or "—"
        c:label(rankX,y,50,26,r.heading and (r.folded and "+" or "–") or rank,14,
            r.heading and "text" or "sub",left and "RIGHT" or "LEFT")
        c:hit(x,y,w,26,r.toggle,r.tip)
    end
    if b<a then
        mid(c,x,212,w,38,side.total==0 and "Waiting for scoreboard" or "No matching players",15,"dim")
    end
    if prev or more then U.pager(c,x+w-183,532,#side.rows,a,b,prev,more) end
end

function D.teams(c,v)
    local w=v.w
    c:rect(0,0,w,v.h,"bg",-8)
    c:rect(0,0,w,58,"nav")
    fit(c,16,3,math.min(440,w-190),20,v.map,12,"dim")
    fit(c,16,23,math.min(440,w-190),30,"Team composition",17)
    button(c,w-157,12,108,v.compact and "Full roster" or "Summary",v.toggle,true)
    icon(c,w-41,13,"Close",v.close,"Close")
    U.teamHeader(c,v,0,58,w,v.compact)
    if v.compact then
        U.teamClasses(c,v,16,137,w-32,39)
        return
    end

    button(c,w-311,12,144,v.headings and "Hide groups" or "Show groups",v.toggleHeadings)
    if v.headings then
        button(c,w-581,12,125,"Expand all",function() v.foldAll(false) end)
        button(c,w-446,12,125,"Collapse all",function() v.foldAll(true) end)
    end
    local center=floor((w-362)/2)
    local width=center-32
    rule(c,16,524,w-32)
    roster(c,v,1,16,width)
    roster(c,v,2,w-16-width,width)
    U.teamClasses(c,v,center,128,362,43)
    if v.clear then
        button(c,center+106,530,150,"All classes",v.clear)
    else
        local count=v.sides[1].total+v.sides[2].total
        mid(c,center,530,362,34,count==1 and "1 player" or count.." players",14,"sub")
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
