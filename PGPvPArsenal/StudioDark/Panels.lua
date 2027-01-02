local _,P=...
local T=P.UI.tooltip
local D=P.studio
local U=D.ui
local mid,icon,button,rule=U.mid,U.icon,U.button,U.rule
local floor,fit=math.floor,U.fit

D.teamWidth,D.teamHeight=1062,572
D.compactWidth,D.compactHeight=394,502

-- Keep faction totals at the outer edges and both rank averages at the seam.
function U.teamHeader(c,v,x,y,w,narrow)
    local half,h=floor(w/2),narrow and 66 or 60
    local center=x+half
    local numberSize=narrow and 17 or 21
    local rankW,size=narrow and 40 or 48,narrow and 16 or 18
    local rankArea=rankW+size+11
    for i,side in ipairs(v.sides) do
        local left=i==1
        local edge=left and x or center
        local count=side.total>0 and side.total or "—"
        c:rect(edge,y,half,h,side.tint,-5,.11)
        c:rect(edge,y,half,2,side.tint,-4)
        if narrow then
            local outer=left and edge+6 or edge+half-86
            fit(c,outer,y+4,80,28,side.label,14,side.tint,"CENTER")
            mid(c,outer,y+32,80,28,count,numberSize,side.tint)
        else
            local outer=left and edge+18 or edge+half-18
            local width=left and 88 or 66
            fit(c,left and outer or outer-width,y,width,h,side.label,18,side.tint,left and "LEFT" or "RIGHT")
            mid(c,left and outer+width or outer-width-42,y,42,h,count,numberSize,side.tint)
        end
        local rankX=left and center-5-rankW or center+5
        local iconX=left and rankX-size-2 or rankX+rankW+2
        fit(c,rankX,y,rankW,h,side.average,numberSize,side.tint,"CENTER")
        c:icon("AverageRank",iconX,y+floor((h-size)/2),size,side.tint)
        local tip=side.label.." average PvP rank|n"..T.field("Average rank",side.average,side.tint)
            .."|n"..T.field("Ranks reported",side.rankCount.." of "..side.total.." players")
        c:hit(left and center-rankArea or center,y,rankArea,h,nil,tip)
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
        local function bar(n,other,left,tint)
            local countX=left and x+2 or x+w-34
            -- A dash is an unknown count, not a zero. Keep the outline
            -- above the selected row and clear of the longest bar.
            if type(n)=="number" and type(other)=="number" and n>other then
                local badgeY=top+floor((step-26)/2)
                c:art("Tile",countX+2,badgeY,28,26,tint,-3,.36)
                c:card(countX+3,badgeY+1,26,24,"bg",-2)
                c:art("Tile",countX+3,badgeY+1,26,24,tint,-1,.07)
            end
            mid(c,countX,top,32,step,n,size+1,n==0 and "dim" or tint)
            local length=floor(span*(tonumber(n) or 0)/v.peak+.5)
            if length>0 then
                c:rect(left and center-54-length or center+54,top+floor((step-6)/2),length,6,tint,-3)
            end
        end
        bar(k.left,k.right,true,"blue")
        bar(k.right,k.left,false,"red")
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
            r.heading and "violet" or r.rank and "sub" or "dim",left and "RIGHT" or "LEFT")
        c:hit(x,y,w,26,r.toggle,r.tip)
    end
    if b<a then
        mid(c,x,212,w,38,side.total==0 and "Waiting for scoreboard" or "No matching players",15,"dim")
    end
    if prev or more then U.pager(c,x+w-183,532,#side.rows,a,b,prev,more) end
end

function U.battleHeader(c,v,title)
    local w=v.w
    U.cover(c,v,0,0,w,58,nil,nil,-7)
    c:rect(0,0,w,58,"shade",-6,.34)
    c:art("MapFade",0,0,math.min(w,410),58,"nav",-5,.97):SetTexCoord(1,0,0,1)
    c:art("MapFade",w-112,0,112,58,"nav",-5,.82)
    fit(c,16,3,math.min(440,w-190),20,v.map,13,"violet")
    U.heading(c,16,23,math.min(440,w-190),30,title,18)
end

function D.teams(c,v)
    local w=v.w
    c:rect(0,0,w,v.h,"bg",-8)
    U.battleHeader(c,v,"Team composition")
    if v.toggle then button(c,w-157,12,108,v.compact and "Full roster" or "Summary",v.toggle,true) end
    icon(c,w-41,13,"Close",v.close,"Close")
    U.teamHeader(c,v,0,58,w,v.compact)
    if v.compact then
        U.teamClasses(c,v,16,137,w-32,39)
        return
    end

    button(c,w-311,12,144,"Group by  •  "..v.grouping,v.nextGrouping,false,
        "Roster grouping|nGroup both teams by class or rank, or choose None.|n|n"
        ..T.field("Left-click","Next grouping","violet").."|n"..T.field("Right-click","Previous grouping","violet"))
    if v.grouping~="None" then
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
    U.heading(c,18,4,413,46,"Studio Dark   /   Edit HUD")
    icon(c,464,11,"Close",v.cancel,"Cancel")
    U.tabs(c,17,56,476,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    U.dropdown(c,v,17,106,173,v.maps,v.map,v.selectMap)
    U.dropdown(c,v,199,106,163,v.states,v.state,v.selectState)
    button(c,371,106,122,v.grid and "Grid on" or "Grid off",v.toggleGrid,v.grid)
    fit(c,17,146,476,30,"Drag panels to reposition them. Shift-click to adjust by 10.",14,"dim")
    for i,f in ipairs(v.fields) do
        local y=184+(i-1)*42
        rule(c,17,y,476)
        local labelWidth=f.slider and 60 or 196
        c:label(20,y,labelWidth,42,f.label,15,"sub")
        local tip=f.label.."|n"..T.field("Current",f.value,"violet").."|n"..f.tip
        c:hit(18,y,labelWidth+2,42,nil,tip)
        local x,w=255,203
        if f.slider then
            local s=f.slider
            x,w=288,62
            local percent=c:label(x,y+5,w,33,f.value,16,"blue","CENTER")
            c:percentSlider(85,y+5,198,s.low,s.high,s.value,percent,f.change,s.preview)
            button(c,358,y+4,135,"Reset to 100%",function() f.change(100) end,false,
                "Restore this panel to WoW's UI scale. Attached panels follow.")
        else
            if f.change then
                icon(c,222,y+6,f.edit and "Minus" or "Left",function() f.change("RightButton") end,tip)
                icon(c,461,y+6,f.edit and "Plus" or "Right",function() f.change("LeftButton") end,tip)
            end
            fit(c,x,y+5,w,33,f.value,16,f.edit and "blue" or "violet","CENTER")
        end
        c:hit(x,y+5,w,33,f.edit and function() f.edit(x,y+5,w,33) end or f.change,tip)
    end
    button(c,17,416,134,"Reset layout",v.reset)
    button(c,264,416,106,"Cancel",v.cancel)
    button(c,383,416,110,"Save",v.save,true)
end
