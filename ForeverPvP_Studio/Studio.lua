local addon,D=...
D.title,D.caption,D.icon="Studio","Adaptive battle library","Play"
D.width,D.height=1328,778
D.light,D.contextual,D.cityShopping,D.sessionRecap=true,true,true,true
-- Graphite light theme. Keep faction and outcome colors distinct.
D.palette={
    bg="F4F5F6",card="FFFFFF",nav="E9EBED",raised="E9EBED",track="D4D8DD",hover="E8ECEF",
    text="181E24",sub="434D56",dim="5D666F",accent="343F4B",active="D3D9DF",dark="131832",
    violet="343F4B",blue="235BAF",red="B73050",mint="077355",gold="915813",timerGold="925401",
    line="E3E6EA",faint="F4F5F6",paper="E8ECEF",soft="CDCFFA",sky="DCE5FB",
    primary="343F4B",tab="FFFFFF",inactive="BCC1D1",winFill="DFF5ED",lossFill="FCE6EA",
}
local U,pages={},{}
D.ui,D.pages=U,pages
local floor,min,max=math.floor,math.min,math.max
local media="Interface\\AddOns\\"..addon.."\\"
local function mid(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 15,color,"CENTER")
end
local function right(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 15,color,"RIGHT")
end
local function rule(c,x,y,w)
    c:rect(x,y,w,1,"line",-2)
end
local function frame(c,x,y,w,h,fill,border)
    c:card(x,y,w,h,border or "track",-7)
    c:card(x+1,y+1,w-2,h-2,fill or "card",-6)
end
local function art(c,file,x,y,w,h,tint,z)
    local t=c:rect(x,y,w,h,tint or "white",z or -5)
    t:SetTexture(media..file..".tga")
    t:SetTexCoord(0,1,0,1)
    return t
end
local function corners(c,x,y,w,h,r,bg,layer)
    for i=0,3 do
        local a,b=i%2,floor(i/2)
        art(c,"Corner",x+(w-r)*a,y+(h-r)*b,r,r,bg or "bg",layer or -1):SetTexCoord(a,1-a,b,1-b)
    end
end
-- Portraits use the 2x2 cover sheet. Each panorama occupies one quarter
-- of Rows vertically. Leave a gutter so adjacent scenes never bleed in.
local crops={Frost={0,0,0,"AV"},Basin={.5,0,1,"AB"},Pines={0,.5,2,"WG"},Isles={.5,.5,3,"DI"}}
local function cover(c,e,x,y,w,h,r,bg,layer)
    local uv=e and crops[e.scene]
    if uv then
        local dx=min(.99,.238*w/h)
        local dy=dx*h/w
        local center=uv[3]*.25+.125
        art(c,"Rows",x,y,w,h,nil,layer):SetTexCoord(.5-dx/2,.5+dx/2,center-dy/2,center+dy/2)
    else art(c,"Dawn",x,y,w,h,nil,layer):SetTexCoord(.59,.99,.1,.9) end
    if r then corners(c,x,y,w,h,r,bg) end
end

-- Keep the body out of the image area. WoW can batch different textures
-- on a single sublayer in a different order than they were submitted.
function U.mapCard(c,e,x,y,w,h,imageHeight,style)
    local border=style=="selected" and "accent" or "track"
    local left,top,width=x+1,y+1,w-2
    c:rect(x,y,w,h,border,-7)
    c:rect(left,top+imageHeight,width,h-imageHeight-2,"card",-6)
    local uv=e and crops[e.scene]
    if style=="poster" and uv then
        local l,t=uv[1]+.003,uv[2]+.002
        art(c,"Covers",left,top,width,imageHeight,nil,-5):SetTexCoord(l,l+.494,t,t+min(.494,.33*imageHeight/width))
    else
        cover(c,e,left,top,width,imageHeight)
        c:art("MapFade",left,top,width,imageHeight,"0B1020",-4,.84):SetTexCoord(1,0,0,1)
        c:rect(left,top,width,imageHeight,"0B1020",-3,.22)
    end
    -- Concentric cutouts keep the one-unit outline around both the image
    -- and the body, including the highlighted card's top corners.
    corners(c,left,top,width,h-2,7,border,-2)
    corners(c,x,y,w,h,8,"bg",-1)
end

local function landscape(c,e,x,y,w,h,r,bg)
    if e then
        local span=min(.95,w/(4*h))
        local dy=min(.97,4*span*h/w)
        c:art(e.scene,x,y,w,h,"white",-6):SetTexCoord(.98-span,.98,.5-dy/2,.5+dy/2)
        c:art("MapFade",x,y,w*.84,h,"0B1230",-5,.98):SetTexCoord(1,0,0,1)
    else
        art(c,"Dawn",x,y,w,h,nil,-7)
        if c.palette.shade then
            c:rect(x,y,w,h,"shade",-6,.26)
            c:art("MapFade",x,y,w*.88,h,"shade",-5):SetTexCoord(1,0,0,1)
            c:art("MapFade",x,y,w*.7,h,"shade",-4,.85):SetTexCoord(1,0,0,1)
        else
            c:art("MapFade",x,y,w*.57,h,"ECECFF",-5,.88):SetTexCoord(1,0,0,1)
        end
    end
    if r then corners(c,x,y,w,h,r,bg) end
end
local function icon(c,x,y,file,fn,tip,color)
    c:icon(file,x+8,y+8,15,color or (fn and "sub" or "inactive"))
    if fn then c:hit(x,y,31,31,fn,tip) end
end
local function button(c,x,y,w,t,fn,primary,tip,h)
    h=h or 34
    if primary then c:card(x,y,w,h,"primary",-2)
    else
        c:card(x,y,w,h,"track",-3)
        c:card(x+1,y+1,w-2,h-2,"card",-2)
    end
    local size=h>36 and 16 or 15
    local pad=math.min(10,math.floor(w/10))
    c.fitHudText(mid(c,x+pad,y,w-pad*2,h,t,size,primary and "white" or "text"),size)
    c:hit(x,y,w,h,fn,tip)
end
-- Use the client font at the regular size unless a dynamic value needs fitting.
local function fit(c,x,y,w,h,t,size,color,align)
    local label=c:label(x,y,w,h,t,size,color,align)
    c.fitHudText(label,size)
    return label
end
U.fit=fit
-- Secondary pages share the 84–118 toolbar, 150–702 body and 710 footer.
function U.toolbar(c,title)
    if title then fit(c,236,84,660,34,title,20) end
    rule(c,236,134,1064)
end
function U.dropdown(c,v,x,y,w,options,selected,choose)
    frame(c,x,y,w,34)
    fit(c,x+13,y,w-43,34,options[selected],15)
    c:icon("Right",x+w-24,y+11,12,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
    local trigger
    trigger=c:hit(x,y,w,34,function()
        -- Keep the full equipment slot list inside the dashboard, even below Specialization.
        local columns=#options>10 and 2 or 1
        local rows=math.ceil(#options/columns)
        local width,height=w*columns,8+rows*32
        local menu=v.filterMenu(trigger,width,height)
        if not menu then return end
        local ui=menu.ui
        ui:begin()
        frame(ui,0,0,width,height)
        if columns==2 then ui:rect(w,8,1,height-16,"line") end
        for i,label in ipairs(options) do
            local left=floor((i-1)/rows)*w
            local top=4+(i-1)%rows*32
            if i==selected then
                ui:card(left+4,top,w-8,32,"active")
                ui:icon("Check",left+w-25,top+9,14,"accent")
            end
            fit(ui,left+13,top,w-43,32,label,15,i==selected and "accent" or "text")
            ui:hit(left+4,top,w-8,32,function()
                menu:Hide()
                if i~=selected then choose(i) end
            end)
        end
        ui:finish()
        menu:Show()
    end)
end
local function tabs(c,x,y,w,values,sel,onSelect)
    c:card(x,y,w,34,"raised",-5)
    for i,t in ipairs(values) do
        local l=x+floor((i-1)*w/#values)
        local width=x+floor(i*w/#values)-l
        if sel==i then c:card(l+3,y+3,width-6,28,"tab",-3) end
        fit(c,l+8,y,width-16,34,t,15,i==sel and "accent" or "sub","CENTER")
        c:hit(l,y,width,34,function() onSelect(i) end)
    end
end
local function pager(c,x,y,n,a,b,back,more)
    fit(c,x-26,y,142,31,n>0 and a.." – "..b.."  of  "..n or "0 results",14,"dim","RIGHT")
    icon(c,x+121,y,"Left",back,"Previous page")
    icon(c,x+152,y,"Right",more,"Next page")
end
function U.slice(c,v,key,rows,capacity)
    local a,b,prev,more=v.slice(key,rows,capacity)
    rule(c,208,710,1120)
    pager(c,1117,726,#rows,a,b,prev,more)
    return a,b
end
function U.outcome(c,x,y,m)
    local won,lost=m.result=="Win",m.result=="Loss"
    c:card(x,y,73,25,won and "winFill" or lost and "lossFill" or "raised",-2)
    fit(c,x+4,y,65,25,won and "Victory" or lost and "Defeat" or m.result or "Partial",14,won and "mint" or lost and "red" or "sub","CENTER")
end
function U.save(c,v,x,y,m)
    if m.bookmarked then c:art("Tile",x,y,30,30,"active",-2); c:icon("Check",x+8,y+8,14,"accent")
    else art(c,"Bookmark",x+8,y+7,15,16,"dim",1) end
    c:hit(x,y,30,30,function() v.toggleBookmark(m) end,m.bookmarked and "Remove bookmark" or "Bookmark match")
end
function U.map(v,m)
    for _,e in ipairs(v.maps) do if m and m.map==e.name then return e end end
end
function U.prefix(e) return e and crops[e.scene][4] or "BG" end
function U.metric(c,x,y,w,k,val,tint)
    fit(c,x,y,w,22,k,14,"dim")
    fit(c,x,y+22,w,32,val,21,tint)
end
-- Reports reserve the end of the detail line for the item level.
U.itemRowHeight=43
function U.itemRow(c,x,y,w,textWidth,key,title,detail,detailWidth)
    rule(c,x,y,w)
    local name,_,tip,click=c:item(x,y+5,34,key)
    local savedName=type(key)=="string" and key:match("%[([^%]]+)%]")
    local label=title or savedName or name or "Item #"..(c.itemID(key) or key)
    fit(c,x+44,y+2,textWidth,21,label,14)
    fit(c,x+44,y+23,detailWidth or textWidth,18,detail,13,"dim")
    return click,tip
end
function U.pct(v) return v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold end
function U.empty(c,x,y,w,label,hint)
    mid(c,x,y,w,33,label,20)
    mid(c,x,y+34,w,26,hint,15,"dim")
end
U.mid,U.right,U.rule,U.frame=mid,right,rule,frame
U.art,U.cover,U.landscape,U.corners=art,cover,landscape,corners
U.icon,U.button,U.tabs,U.pager=icon,button,tabs,pager

local function sidebar(c,v)
    local p=v.page
    c:rect(0,64,208,v.h-64,"nav",-8)
    c:rect(207,64,1,v.h-64,"line",-7)
    local function nav(y,t,file,fn,on,count)
        local color=on and "accent" or "sub"
        if on then c:card(11,y,185,35,"active",-5) end
        if file=="Bookmark" then art(c,file,24,y+10,14,15,color,1)
        else c:icon(file,24,y+10,15,color) end
        fit(c,51,y,count and 85 or 136,35,t,15,color)
        if count then fit(c,137,y,49,35,count,13,on and "accent" or "dim","RIGHT") end
        c:hit(11,y,185,35,fn)
    end
    local library=p=="history" or p=="match"
    nav(73,"Now","Overview",function() v.go("home") end,p=="home")
    nav(111,"Library","Ledger",function() v.history(nil,{}) end,library and not v.view.saved,v.s.n)
    nav(149,"Bookmarks","Bookmark",function() v.history(nil,{saved=true}) end,library and v.view.saved)
    nav(187,"Progress","Ranks",function() v.records() end,p=="records")
    nav(225,"Weekly quests","Field",function() v.go("quests") end,p=="quests")
    nav(263,"World PvP","Players",function() v.world(1) end,p=="world")
    rule(c,19,315,168)
    c:label(23,328,128,28,"QUICK LAUNCH",13,"dim")
    icon(c,159,326,"Maps",function() v.map() end,"Compare battlegrounds")
    for i,e in ipairs(v.maps) do
        local y=365+(i-1)*42
        local recent=e.summary.matches[1]
        local on=v.focus==e
        if on then c:card(11,y,185,38,"active",-6) end
        cover(c,e,22,y+6,26,26,5,on and "active" or "nav")
        fit(c,57,y,134,38,e.name,14,on and "accent" or "sub")
        c:hit(11,y,185,38,function(b)
            if recent and b~="RightButton" then v.match(recent,e) else v.map(e) end
        end,recent and "Latest match • "..v.stamp(recent.ended).."|nRight-click for map details" or "Map details")
    end
    rule(c,19,543,168)
    nav(560,"Rewards","Gear",function() v.rewards("ranks") end,p=="gear" and v.scope~="favorites")
    nav(598,"Wishlist","Check",function() v.rewards("favorites") end,v.scope=="favorites")
    nav(662,"Settings","Settings",function() v.settings(1) end,p=="settings")
    rule(c,19,706,168)
    c:art("Disc",18,726,32,32,"active")
    c:icon("Characters",26,734,16,"accent"):SetDrawLayer("ARTWORK",2)
    fit(c,58,719,133,23,v.name,15)
    c:label(58,742,116,21,(v.offline and "Saved  •  " or "").."Rank "..(v.rank or "—"),13,"dim")
    c:icon("Right",176,746,12,"dim")
    c:hit(11,707,186,66,function() v.go("characters") end,v.name.."|n"..v.rankTip.."|nSwitch character")
end
function U.search(c,v,x,y,w,hint)
    frame(c,x,y,w,34,"faint")
    art(c,"Search",x+12,y+10,14,14,"dim",1)
    v.search(x+27,y,w-30,34,hint)
end

local titles={maps="Battlegrounds",history="Match library",match="Battle report",records="Progress",
    gear="Rewards",quests="Weekly quests",world="World PvP",settings="Settings",designs="Interfaces",characters="Characters"}
U.headers={"Standard","Faction","Tiles"}
local markNames={Frost="AV",Basin="AB",Pines="WSG",Isles="DI"}
local function brand(c,v,faction,tiles)
    if faction then
        c:art(v.factionSky,0,0,v.w,63,"white",-7):SetTexCoord(0,1,.28,.7)
        c:rect(0,0,v.w,63,"bg",-6,.72)
    else
        c:rect(0,0,v.w,63,tiles and "nav" or "card",-8)
    end
    local title=v.page=="history" and v.view.saved and "Bookmarks" or v.scope=="favorites" and "Wishlist" or titles[v.page]
    c:art("Tile",19,17,30,30,"primary",-3)
    c:icon(title and "Left" or "Play",27,24,16,"white")
    fit(c,60,title and 8 or 0,142,title and 26 or 63,"Forever PvP",19)
    if title then fit(c,60,34,142,21,title,13,"sub") end
    if title then c:hit(12,6,42,50,v.back,"Back to previous view") end
    local left=title and 54 or 12
    c:hit(left,6,201-left,50,function() v.go("home") end,"Open Now")
end

local function rankSummary(c,v,faction,tiles)
    local pct=U.pct(v)
    local progress=v.rank==14 and "Maximum" or pct and v.digits(v.step).." / "..v.digits(v.threshold) or "Unavailable"
    local percent=pct and string.format("%.1f%%",min(1,max(0,pct))*100) or ""
    local rank="Rank "..(v.rank or "—")
    if tiles then
        c:card(209,7,268,49,"card",-4)
        fit(c,222,9,71,20,rank,15)
        fit(c,293,9,171,20,progress.."   "..percent,13,"sub","RIGHT")
        c:bar(222,30,242,3,pct,"accent")
        if v.weekly then
            c:label(222,34,90,20,"Weekly RP",12,"sub")
            fit(c,312,34,152,20,v.weekly,13,"mint","RIGHT")
        end
    elseif faction then
        fit(c,220,6,78,26,rank,17)
        if v.weekly then fit(c,298,6,171,26,"Weekly RP  "..v.weekly,12,"mint","RIGHT") end
        c:rect(220,35,249,18,"202C41",-4)
        c:bar(220,35,249,18,pct,"187363",0)
        fit(c,228,35,165,18,progress,12,"white")
        right(c,394,35,67,18,percent,12,"white")
    else
        fit(c,220,4,81,24,rank,16)
        fit(c,301,4,168,24,progress,13,"sub","RIGHT")
        c:bar(220,30,249,4,pct,"accent")
        fit(c,220,35,182,24,v.weekly and "Weekly RP  "..v.weekly or "",12,"mint")
        right(c,402,35,67,24,percent,13,"accent")
    end
    c:hit(209,5,268,53,nil,v.rankTip)
end

local function balances(c,v,faction,tiles)
    if not tiles then
        for _,x in ipairs({201,487,702}) do c:rect(x,14,1,36,"track") end
    end
    for i,stat in ipairs({{"Honor","Honor",v.honor,"gold"},{"Ranks","RP",v.rp,"mint"}}) do
        local x=493+(i-1)*103
        if tiles then
            c:card(x-7,7,96,49,"card",-4)
            c:icon(stat[1],x+1,22,19,stat[4])
            fit(c,x+25,10,60,18,stat[2],12,"sub")
            fit(c,x+25,28,60,24,v.digits(stat[3]),16,stat[4])
        else
            c:icon(stat[1],x+16,12,14,stat[4])
            c:label(x+36,8,61,20,stat[2],13,"sub")
            fit(c,x+16,28,80,27,v.digits(stat[3]),18,stat[4])
        end
        c:hit(x,9,92,44,nil,i==1 and "Current honor" or "Current rank points")
    end
    if tiles then c:card(692,7,286,49,"card",-4) end
    for i,e in ipairs(v.maps) do
        local x=714+(i-1)*68
        local value,abbr=v.digits(e.marks),markNames[e.scene]
        local tip=e.name.." marks"
        if faction then
            x=724+(i-1)%2*134
            local y=7+floor((i-1)/2)*26
            c:item(x,y,23,e.id,nil,false,true)
            c:label(x+29,y,38,23,abbr,12,"sub")
            fit(c,x+67,y,42,23,value,15,nil,"RIGHT")
            c:hit(x+23,y,88,23,nil,tip)
        elseif tiles then
            x=703+(i-1)*69
            c:item(x,19,26,e.id,nil,false,true)
            fit(c,x+28,12,39,40,value,15)
            c:hit(x+26,12,41,40,nil,tip)
        else
            mid(c,x,6,59,23,abbr,12,"dim")
            c:item(x+4,29,24,e.id,nil,false,true)
            fit(c,x+31,29,37,24,value,15)
            c:hit(x,6,59,23,nil,tip)
            c:hit(x+28,29,40,24,nil,tip)
        end
    end
end

local function header(c,v)
    local faction,tiles=v.headerStyle=="Faction",v.headerStyle=="Tiles"
    brand(c,v,faction,tiles)
    rankSummary(c,v,faction,tiles)
    balances(c,v,faction,tiles)
    c:rect(992,15,1,33,"track")
    icon(c,996,16,"Left",function() v.setPeriod(1+(v.period-2)%#v.periods) end,"Previous period")
    fit(c,1027,15,79,34,v.periods[v.period],15,nil,"CENTER")
    icon(c,1106,16,"Right",function() v.setPeriod(1+v.period%#v.periods) end,"Next period")
    c:rect(1155,20,1,24,"track")
    icon(c,1174,16,"MoveCursor",function() v.edit(1) end,"Edit HUD")
    icon(c,1221,16,"BattleHUD",function() v.go("designs") end,"Change interface")
    icon(c,1275,16,"Close",v.close,"Close")
    rule(c,0,63,v.w)
end
function D.draw(c,v)
    c:rect(208,64,v.w-208,v.h-64,"bg",-8)
    sidebar(c,v)
    header(c,v)
    pages[v.page](c,v)
end
