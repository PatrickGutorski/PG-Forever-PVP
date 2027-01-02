local addon,P=...
local T=P.UI.tooltip
local D=P.studio
local U,pages={},{}
D.ui,D.pages=U,pages
local floor,min,max=math.floor,math.min,math.max
local media="Interface\\AddOns\\"..addon.."\\StudioDark\\"
local function mid(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 15,color,"CENTER")
end
local function right(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 15,color,"RIGHT")
end
local function rule(c,x,y,w)
    c:rect(x,y,w,1,"line",-2)
end
local function frame(c,x,y,w,h,fill,border,squareLeft)
    c:card(x,y,w,h,border or "track",-7,squareLeft)
    c:card(x+1,y+1,w-2,h-2,fill or "card",-6,squareLeft)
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

function U.matchBackground(c,e,x,y,h)
    local w=224
    cover(c,e,x,y+1,w,h-1,nil,nil,-6)
    c:rect(x,y+1,w,h-1,"bg",-5,.53)
    c:art("MapFade",x+w-100,y+1,100,h-1,"bg",-4)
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

local function landscape(c,e,x,y,w,h,r,bg,background)
    if e then
        local span=min(.95,w/(4*h))
        local dy=min(.97,4*span*h/w)
        c:art(e.scene,x,y,w,h,"white",-6):SetTexCoord(.98-span,.98,.5-dy/2,.5+dy/2)
        c:art("MapFade",x,y,w*.84,h,"0B1230",-5,.98):SetTexCoord(1,0,0,1)
    else
        art(c,background or "Dawn",x,y,w,h,nil,-7)
        c:rect(x,y,w,h,"shade",-6,.26)
        c:art("MapFade",x,y,w*.88,h,"shade",-5):SetTexCoord(1,0,0,1)
        c:art("MapFade",x,y,w*.7,h,"shade",-4,.85):SetTexCoord(1,0,0,1)
    end
    if r then corners(c,x,y,w,h,r,bg) end
end
local function icon(c,x,y,file,fn,tip,color)
    c:icon(file,x+8,y+8,15,color or (fn and "sub" or "inactive"))
    if fn then c:hit(x,y,31,31,fn,tip) end
end
function U.wishlistButton(c,x,y,item,addColor)
    if item.saved then
        icon(c,x,y,"Minus",item.favorite,"Remove from wishlist","red")
    else
        icon(c,x,y,"Plus",item.favorite,"Add to wishlist",addColor)
    end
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
    local label=mid(c,x+pad,y,w-pad*2,h,t,size,primary and "white" or "sky")
    c.fitHudText(label,size)
    if tip==t and not label:IsTruncated() then tip=nil end
    return c:hit(x,y,w,h,fn,tip)
end
-- Use the client font at the regular size unless a dynamic value needs fitting.
local function fit(c,x,y,w,h,t,size,color,align,verbatim)
    local label=c:label(x,y,w,h,t,size,color,align,nil,verbatim)
    c.fitHudText(label,size)
    return label
end
U.fit=fit
function U.heading(c,x,y,w,h,title,size)
    return fit(c,x,y,w,h,title,size or 19,"sky")
end
-- Secondary pages share the 84–118 toolbar, 150–702 body and 710 footer.
function U.toolbar(c,title)
    if title then U.heading(c,236,84,660,34,title,20) end
    rule(c,236,134,1064)
end
local classStep=36
local function gearIcon(ui,x,y,size,token,spec)
    if token=="ALL" then
        ui:icon("Players",x+1,y+1,size-2,"accent")
        return
    end
    local tint=ui.classColors[ui.classIndex[token]]
    ui:rect(x-1,y-1,size+2,size+2,tint,-2,.65)
    local file=spec and P.itemIndicators.specTexture(token,spec)
    if file then
        local icon=ui:art("Strip",x,y,size,size,"white")
        icon:SetTexture(file)
        icon:SetTexCoord(.07,.93,.07,.93)
    else ui:classIcon(token,x,y,size) end
end

-- Rank zero represents the aggregate filter (all ranks or multiple ranks).
local function rankIcon(ui,x,y,rank)
    if rank==0 then
        ui:icon("Ranks",x+2,y+2,16,ui.statColors.rp)
        return
    end
    local badge=ui:art("Strip",x,y,20,20,"white")
    badge:SetTexture(("Interface\\PvPRankBadges\\PvPRank%02d"):format(rank))
end

local function menuOption(ui,left,top,w,label,active,choose,token,branch,spec,rank)
    local h=token and classStep or 32
    local x,right=left+13,left+w-25
    local center=top+h/2
    if token then
        gearIcon(ui,x,center-10,20,token,spec)
        x=x+30
        if branch then ui:icon("Right",right,center-6,12,"accent") end
        if not spec then right=right-21 end
    elseif rank then
        rankIcon(ui,x,center-10,rank)
        x=x+28
    end
    if active then
        ui:card(left+4,top,w-8,h,"active")
        if token then ui:rect(left+4,top+6,3,h-12,"accent",-3) end
        ui:icon("Check",right,center-7,14,"accent")
    end
    fit(ui,x,top,right-x-5,h,label,15,active and "violet" or "sub")
    return ui:hit(left+4,top,w-8,h,choose)
end

local function submenu(menu,row,top,token,choices,selected,choose)
    local sub=menu.submenu
    sub:Hide()
    if not choices then return end
    local ui,w,h=sub.ui,192,8+#choices*classStep
    sub:SetSize(w,h)
    sub:ClearAllPoints()
    sub:SetPoint("TOPLEFT",menu,"TOPRIGHT",0,4-top)
    ui:begin()
    frame(ui,0,0,w,h,nil,nil,true)
    -- Join the two menus at the hovered class, even after the cursor moves across.
    ui:rect(0,5,2,classStep-2,ui.classColors[ui.classIndex[token]],-3)
    for i,label in ipairs(choices) do
        menuOption(ui,0,4+(i-1)*classStep,w,label,label==selected,function()
            menu:Hide()
            choose(label)
        end,token,nil,label)
    end
    ui:finish()
    sub.ownerRow=row
    row:LockHighlight()
    sub:Show()
end

-- Give the pointer time to cross adjacent rows on its way to a lower specialization.
local function classHover(sub,row,open)
    return function()
        sub.pending=nil
        if not sub:IsShown() then open(); return end
        if sub.ownerRow==row then return end
        sub.pending=open
        C_Timer.After(.14,function()
            if sub.pending==open and row:IsMouseOver() then open() end
        end)
    end
end

function U.dropdown(c,v,x,y,w,options,selected,choose,branches)
    frame(c,x,y,w,34)
    local multi=type(selected)=="table"
    local rank=multi and selected.rank
    local title=multi and selected.summary or options[selected]
    local start=x+13
    if branches then
        gearIcon(c,x+10,y+8,18,branches.tokens[selected])
        start=x+36
        if branches.selected then title=title.." • "..branches.selected end
    elseif rank then
        rankIcon(c,x+9,y+7,rank)
        start=x+36
    end
    fit(c,start,y,x+w-start-30,34,title,15,"sky")
    c:icon("Right",x+w-24,y+11,12,"accent"):SetTexCoord(0,1,1,1,0,0,1,0)
    local trigger
    trigger=c:hit(x,y,w,34,function()
        -- Keep long lists inside the window, including the narrower HUD editor.
        local columns=#options>10 and 2 or 1
        local rows=math.ceil(#options/columns)
        local step,gap=branches and classStep or 32,branches and 8 or 0
        local width,height=w*columns,8+rows*step+gap
        local offset=min(0,(v.w or D.width)-17-x-width)
        local menu=c:filterMenu(trigger,width,height,offset)
        if not menu then return end
        local ui=menu.ui
        local function drawMenu()
            ui:begin()
            frame(ui,0,0,width,height)
            if branches then rule(ui,13,4+step+gap/2,w-26) end
            if columns==2 then ui:rect(w,8,1,height-16,"line") end
            for i,label in ipairs(options) do
                local left=floor((i-1)/rows)*w
                local top=4+(i-1)%rows*step+(i>1 and gap or 0)
                local active=i==selected or multi and selected.checked(i)
                local choices=branches and branches[i]
                local token=branches and branches.tokens[i]
                local row=menuOption(ui,left,top,w,label,active,function()
                    if multi then
                        choose(i)
                        drawMenu()
                    else
                        menu:Hide()
                        if i~=selected or (branches and branches.selected) then choose(i) end
                    end
                end,token,choices,nil,rank and i-1)
                -- The same row buttons are reused by every dropdown.
                row:SetScript("OnEnter",branches and classHover(menu.submenu,row,function()
                    submenu(menu,row,top,token,choices,active and branches.selected,function(spec) choose(i,spec) end)
                end) or nil)
            end
            ui:finish()
        end
        drawMenu()
        menu:Show()
    end)
end
local function tabs(c,x,y,w,values,sel,onSelect)
    c:card(x,y,w,34,"raised",-5)
    for i,t in ipairs(values) do
        local l=x+floor((i-1)*w/#values)
        local width=x+floor(i*w/#values)-l
        if sel==i then
            c:card(l+3,y+3,width-6,28,"tab",-3)
            c:rect(l+12,y+30,width-24,2,"accent",-2)
        end
        fit(c,l+8,y,width-16,34,t,15,i==sel and "text" or "sub","CENTER")
        c:hit(l,y,width,34,function() onSelect(i) end)
    end
end
local function pager(c,x,y,n,a,b,back,more)
    local label="0 results"
    if n>0 then
        local range=a.." – "..b
        label=P.locale=="enUS" and range.."  of  "..n or P.phrase("{1} of {2}",range,n)
    end
    fit(c,x-26,y,142,31,label,14,n>0 and "sub" or "dim","RIGHT")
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
    local tip=v.page=="match" and (m.bookmarked and "Remove bookmark" or "Bookmark match")
    c:hit(x,y,30,30,function() v.toggleBookmark(m) end,tip)
end
function U.map(v,m)
    for _,e in ipairs(v.maps) do if m and m.map==e.name then return e end end
end
function U.prefix(e) return e and crops[e.scene][4] or "BG" end
function U.statLabel(c,x,y,w,h,key,title)
    c:icon(c.statIcons[key],x,y+floor((h-14)/2),14,c.statColors[key])
    fit(c,x+22,y,w-22,h,title,14,"sub")
end
-- Align missing quantities under the same mark in the price.
function U.itemCost(c,x,y,w,item,compact)
    local marks=item.marks
    local offset=compact and w-#marks*50 or 152
    local textWidth=#marks>0 and offset-6 or w
    local tint=item.hasCurrencyCost and c.statColors.honorGained or "sub"
    fit(c,x,y,textWidth,21,item.price,compact and 14 or 15,item.partsOwned and c.ownedColor or tint)
    if not compact then
        fit(c,x,y+21,textWidth,18,item.short or item.slot or "",13,item.short and "red" or "dim")
    end
    if #marks==0 then return end
    local span=floor((w-offset)/#marks)
    local height=compact and 21 or 39
    local size=compact and 19 or 29
    for i,mark in ipairs(marks) do
        local pos=x+offset+(i-1)*span
        local left,width=pos+size+5,span-size-5
        c:item(pos,y+(height-size)/2,size,mark.id)
        local short=not compact and mark.short
        fit(c,left,y,width,short and 21 or height,mark.count,compact and 14 or 15,c.statColors.marks)
        if short then
            fit(c,left,y+21,width,18,width<56 and "-"..short or short.." short",13,"red")
        end
    end
end

-- Reports reserve the end of the detail line for the item level.
U.itemRowHeight=43
function U.itemRow(c,x,y,w,textWidth,key,title,detail,detailWidth)
    rule(c,x,y,w)
    local name,_,_,click=c:item(x,y+5,34,key)
    local savedName=type(key)=="string" and key:match("%[([^%]]+)%]")
    local label=title or savedName or name or "Item #"..(c.itemID(key) or key)
    fit(c,x+44,y+2,textWidth,21,label,15,"sky",nil,true)
    fit(c,x+44,y+23,detailWidth or textWidth,18,detail,13,"dim")
    return click
end
function U.pct(v) return v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold end
function U.empty(c,x,y,w,label,hint,action)
    mid(c,x,y,w,33,label,19,"sky")
    local description=mid(c,x,y+34,w,26,hint,15,"dim")
    if action then
        local width=min(w,math.ceil(description:GetStringWidth())+16)
        c:hit(x+floor((w-width)/2),y+34,width,26,action)
    end
end
U.mid,U.right,U.rule,U.frame=mid,right,rule,frame
U.art,U.cover,U.landscape,U.corners=art,cover,landscape,corners
U.icon,U.button,U.tabs,U.pager=icon,button,tabs,pager

-- Portraits.tga has four columns and five rows. Each race occupies a
-- consecutive pair of tiles in UnitSex order. Both Skyborne use one race token.
local portraitPairs={Human=0,Dwarf=2,NightElf=4,Gnome=6,Orc=8,Troll=10,Tauren=12,Scourge=14,Undead=14}
local skybornePairs={[1]=16,[0]=18}
function U.portrait(c,x,y,size,profile,bg)
    local pair=profile and portraitPairs[profile.race]
    if profile and profile.race=="Skyborne" then pair=skybornePairs[profile.team] end
    if not pair or (profile.sex~=2 and profile.sex~=3) then
        c:art("Disc",x,y,size,size,"active",-3)
        c:icon("Characters",x+size/4,y+size/4,size/2,"accent")
        return
    end
    local tile=pair+profile.sex-2
    local col,row=tile%4,floor(tile/4)
    -- Inset each edge to avoid sampling the adjacent portrait at small sizes.
    local pad=.02
    art(c,"Portraits",x,y,size,size,"white",-3):SetTexCoord(
        (col+pad)/4,(col+1-pad)/4,(row+pad)/5,(row+1-pad)/5)
    corners(c,x,y,size,size,floor(size/8),bg,-2)
end

local function sidebar(c,v)
    local p=v.page
    c:rect(0,0,208,v.h,"nav",-8)
    c:rect(207,0,1,v.h,"line",-7)
    c:helmet(18,16)
    fit(c,60,0,137,63,"PvP Arsenal",19,"sky")
    c:hit(12,6,184,50,function() v.go("home") end)
    local y=74
    local tint
    local function section(label,color)
        tint=color
        c:label(24,y,164,22,label,13,tint)
        y=y+29
    end
    local function item(t,file,fn,on,count)
        if on then
            c:card(11,y,185,35,"active",-5)
            c:rect(11,y+8,3,19,tint,-4)
        end
        if file=="Bookmark" then art(c,file,24,y+10,14,15,tint,1)
        else c:icon(file,24,y+10,15,tint) end
        fit(c,51,y,count and 85 or 136,35,t,16,on and "text" or "sub")
        if count then fit(c,137,y,49,35,v.digits(count),14,count>0 and tint or "dim","RIGHT") end
        c:hit(11,y,185,35,fn)
        y=y+39
    end
    section("OVERVIEW","accent")
    item("Now","Overview",function() v.go("home") end,p=="home" or p=="records")
    item("World PvP","Players",function() v.world(1) end,p=="world")
    item("Weekly quests","Field",function() v.go("quests") end,p=="quests")

    y=y+18
    section("GEAR",c.statColors.honorGained)
    item("Rewards","Gear",function() v.rewards("ranks") end,p=="gear" and v.scope~="favorites")
    item("Wishlist","Check",function() v.rewards("favorites") end,v.scope=="favorites",v.wishlistCount or 0)

    local library=p=="history" or p=="match"
    y=y+18
    section("MATCHES",c.statColors.games)
    item("Battlegrounds","Maps",function() v.map() end,p=="maps")
    item("Library","Ledger",function() v.history(nil,{}) end,library and not v.view.saved)
    item("Bookmarks","Bookmark",function() v.history(nil,{saved=true}) end,library and v.view.saved,v.bookmarkCount)

    rule(c,19,652,168)
    y,tint=662,"accent"
    item("Settings","Settings",function() v.settings(1) end,p=="settings")
    rule(c,19,706,168)
    U.portrait(c,14,722,40,v.selectedCharacter,"nav")
    fit(c,66,722,106,21,v.name,16,v.selectedCharacter and v.selectedCharacter.classColor or "sky",nil,true)
    fit(c,66,743,106,19,(v.offline and "Saved • " or "").."Rank "..(v.rank or "—"),13,v.rank and c.statColors.rp or "dim")
    c:icon("Right",178,736,12,"accent")
    c:hit(11,707,186,66,function() v.go("characters") end)
end
function U.search(c,v,x,y,w,hint)
    frame(c,x,y,w,34,"faint")
    art(c,"Search",x+12,y+10,14,14,"dim",1)
    v.search(x+27,y,w-30,34,hint)
end

local progressSize=13
local function headerLabel(c,x,w,title,file,tint)
    if file then
        c:icon(file,x,12,14,tint)
        x,w=x+20,w-20
    end
    fit(c,x,9,w,20,title,15,"sky")
end

local function headerProgress(c,x,barWidth,pct,progress,fill,tint,short)
    if pct then pct=min(1,max(0,pct)) end
    c:rect(x,33,barWidth,20,"202C41",-4)
    c:bar(x,33,barWidth,20,pct,fill,0)
    local label=c:label(x+8,33,barWidth-(pct and 66 or 16),20,progress,progressSize,pct and "text" or "sub","LEFT",true)
    c.fitHudText(label,progressSize,short)
    if pct then
        local percent=pct<1 and min(99.9,pct*100) or 100
        fit(c,x+barWidth-58,33,50,20,string.format("%.1f%%",percent),progressSize,tint,"RIGHT")
    end
end

local function sessionRates(c,v)
    local tip="Current session|n"
    if v.offline then
        tip=tip.."Live rates are unavailable for saved characters."
    elseif not v.sessionStarted then
        tip=tip.."Your session starts when you enter a battleground."
    else
        tip=tip..T.field("Honor per hour",v.digits(v.sessionHonorHour),"honorGained")
            .."|n"..T.field("Rank points per hour",v.digits(v.sessionRPHour),"rp")
            .."|n|nIncludes queue and idle time. Changing the selected period does not affect these rates."
    end
    local function rate(x,w,value,unit,tint)
        local text=value and v.digits(value)..unit or "—"
        local color=value and tint or "dim"
        local label=fit(c,x+18,9,w-18,20,text,14,color,"RIGHT")
        c:icon("Clock",x+w-min(w-18,math.ceil(label:GetStringWidth()))-18,13,12,color)
        c:hit(x,5,w,26,nil,tip)
    end
    rate(334,114,v.sessionRPHour," RP/h",c.statColors.rp)
    rate(554,94,v.sessionHonorHour,"/h",c.statColors.honorGained)
end

local function rankSummary(c,v)
    local pct=U.pct(v)
    local progress=v.rank==14 and "Maximum" or pct and v.digits(v.step).." / "..v.digits(v.threshold) or "Unavailable"
    local x,w=224,224
    headerLabel(c,x,110,"Rank "..(v.rank or "—"),"Ranks",c.statColors.rp)
    headerProgress(c,x,w,pct,progress,"rankFill",c.statColors.rp)
    c:hit(x,5,110,26,nil,v.rankTip)
    c:hit(x,31,w,27,nil,v.rankTip)
end

local function questSummary(c,v)
    local q=v.currentQuest
    local x,w=936,180
    headerLabel(c,x,q and w-72 or w,q and "PvP Quest" or "PvP Quests","Field","accent")
    if q then
        fit(c,x+w-68,9,68,20,"Week "..q.week,14,"violet","RIGHT")
        local status=q.status=="Ready to turn in" and "Ready" or q.status
        local progress=q.pct and q.short.."  "..status:gsub(" / ","/") or status
        headerProgress(c,x,w,q.pct,progress,"questFill","violet",status)
    else
        headerProgress(c,x,w,v.questCompletion,v.questSummary,"questFill","violet")
    end
    c:hit(x-12,5,w+24,53,v.openQuests)
end

local function honorSummary(c,v)
    local x,w=480,168
    local totals=v.wishlistTotals
    local wishlist=totals and totals.honor>0
    local goal=wishlist and totals.honor or v.honorCap
    local balance,target=v.digits(v.honor),v.digits(goal)
    local progress=balance.." / "..target
    local short=progress:gsub("[, ]","")
    local pct=v.honor and v.honor/goal
    local tip="Honor|n"..T.field("Current honor",balance,"honorGained")
        .."|n"..T.field(wishlist and "Wishlist honor" or "Honor cap",target,"honorGained")
    if pct then
        local remaining=v.digits(goal-v.honor)
        if wishlist then
            tip=tip.."|n"..(pct>=1 and T.color("Honor cost covered","mint") or T.color(remaining.." honor still needed","timerGold"))
            if goal>v.honorCap then tip=tip.."|n"..T.field("Honor cap",v.digits(v.honorCap),"gold").."|nBuy items in stages." end
        else
            tip=tip.."|n"..(pct>=1 and T.color("Honor cap reached","mint") or remaining.." honor until cap")
        end
    end
    if totals and totals.unknown>0 then tip=tip.."|nUnpriced items excluded." end
    headerLabel(c,x,68,"Honor","Honor",c.statColors.honorGained)
    headerProgress(c,x,w,pct,progress,"honorFill",c.statColors.honorGained,short)
    c:hit(x,5,74,26,nil,tip)
    c:hit(x,31,w,27,function() v.rewards("favorites") end,tip..T.action("Open wishlist"))
end

local function marksSummary(c,v)
    local left,width=680,224
    headerLabel(c,left,width,"Marks","Marks",c.statColors.marks)
    c:hit(left,9,80,20,nil,"Battleground marks|nHover over a count to see the battleground name.")
    -- Distribute the space between complete icon/count pairs. Fixed icon
    -- positions leave visibly different gaps for single and triple digits.
    local labels,free={},width
    for i,e in ipairs(v.maps) do
        local tint=(e.marks or 0)>0 and c.statColors.marks or "dim"
        local label=fit(c,left,33,28,20,v.digits(e.marks),14,tint)
        local span=26+min(28,math.ceil(label:GetStringWidth()))
        labels[i]={text=label,span=span}
        free=free-span
    end
    local gap=free/max(1,#labels-1)
    local x=left
    for i,e in ipairs(v.maps) do
        local pair=labels[i]
        local pos=floor(x+.5)
        c:item(pos,31,24,e.id,nil,false,true)
        pair.text:ClearAllPoints()
        pair.text:SetPoint("TOPLEFT",pos+26,-33)
        c:hit(pos+24,31,pair.span-24,24,nil,e.name.."|n"..T.field("Marks",v.digits(e.marks),"marks"))
        x=x+pair.span+gap
    end
end

local function header(c,v)
    c:rect(208,0,v.w-208,63,"card",-8)
    for _,x in ipairs({464,664,920,1132,1264}) do c:rect(x,12,1,40,"track") end
    sessionRates(c,v)
    rankSummary(c,v)
    honorSummary(c,v)
    marksSummary(c,v)
    questSummary(c,v)
    icon(c,1136,16,"Left",function() v.setPeriod(1+(v.period-2)%#v.periods) end,"Previous period")
    fit(c,1167,15,62,34,v.periods[v.period],14,"violet","CENTER")
    icon(c,1229,16,"Right",function() v.setPeriod(1+v.period%#v.periods) end,"Next period")
    icon(c,1275,16,"Close",v.close,"Close")
    rule(c,208,63,v.w-208)
end
function D.draw(c,v)
    c:rect(208,64,v.w-208,v.h-64,"bg",-8)
    sidebar(c,v)
    header(c,v)
    pages[v.page](c,v)
end
