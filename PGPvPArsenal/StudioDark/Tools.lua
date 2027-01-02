local _,P=...
local T=P.UI.tooltip
local D=P.studio
local U,pages=D.ui,D.pages
local right,button,icon,tabs=U.right,U.button,U.icon,U.tabs
local rule,frame=U.rule,U.frame
local floor,fit=math.floor,U.fit

local function rates(c,v)
    button(c,1099,84,201,v.queued and "Including queues" or "Battle time only",v.toggleQueue,false,
        "Click to switch hourly rates. Queue rates require known wait times.")
end
local function standings(c,v)
    for i,map in ipairs(v.maps) do
        local y=450+(i-1)*75
        rule(c,940,y,360)
        fit(c,940,y+6,207,27,map.name,16,"sky")
        fit(c,1152,y+6,148,27,map.tier or "Unavailable",14,map.rep and "reputation" or "dim","RIGHT")
        if map.rep then c:reputationProgress(940,y+39,360,map.rep,map.amount)
        else c:label(940,y+35,360,24,"No reputation recorded",13,"dim") end
        c:hit(940,y,360,75,function() v.map(map) end,map.amount and map.detail or "Map details")
    end
end
local function details(c,v,e)
    local s=e and e.summary or v.s
    local stats=e or v
    local pace=v.queued and s.farm or s
    local title=e and e.name or v.name.."    /    Rank "..(v.rank or "—")
    U.toolbar(c,title)
    button(c,913,84,174,"Match library",function() v.history(e) end)
    rates(c,v)
    U.landscape(c,e,236,150,688,244,10,nil,"Progress")
    if e then
        fit(c,264,172,430,26,e.faction or "Reputation",15,"sub")
        fit(c,264,202,430,38,e.tier or "Standing unavailable",26,e.rep and "reputation" or "sky")
        if e.rep then c:reputationProgress(264,248,320,e.rep,e.amount) end
        fit(c,264,276,430,26,c.statText("marks",v.digits(e.marks)).." marks",16,"sub")
        if e.amount then c:hit(236,150,688,162,nil,e.detail) end
        button(c,264,330,170,"Faction rewards",function() v.rewards("maps",e) end,true,nil,38)
        button(c,446,330,146,"All maps",function() v.map() end,false,nil,38)
    else
        fit(c,264,168,380,22,"RANK PROGRESS",13,"violet")
        fit(c,264,194,420,38,v.goal.progress,25,U.pct(v) and c.statColors.rp or "sky")
        c:bar(264,244,320,7,U.pct(v),c.statColors.rp)
        fit(c,264,260,420,24,v.goal.estimate or v.goal.reward or "",15,"sub")
        c:icon(c.statIcons.honorGained,264,290,14,c.statColors.honorGained)
        fit(c,286,286,137,23,v.digits(v.honor).." honor",14,c.statColors.honorGained)
        c:icon(c.statIcons.rp,434,290,14,c.statColors.rp)
        fit(c,456,286,128,23,v.digits(v.rp).." RP",14,c.statColors.rp)
        if v.rankTip~=v.goal.progress then c:hit(236,150,688,162,nil,v.rankTip) end
        button(c,264,330,150,"Rank gear",function() v.rewards("ranks") end,true,nil,38)
        button(c,426,330,162,"Weekly quests",function() v.go("quests") end,false,nil,38)
    end
    frame(c,940,150,360,244,"card")
    c:rect(1120,170,1,204,"line")
    for i,k in ipairs({{"games",stats.lifetime and "Lifetime games" or "Battles",stats.games},{"winRate","Win rate",stats.rate},
        {"wins","Wins",stats.wins},{"losses","Losses",stats.losses},
        {"honorGained","Honor / hour",v.digits(pace.hour)},{"rp","RP / hour",v.digits(pace.rpHour)}}) do
        local x,y=960+(i-1)%2*180,171+floor((i-1)/2)*74
        local tint=k[3]=="—" and "dim" or c.statColors[k[1]]
        c:compactStatTitle(x,y,140,k[1],k[2],nil,14,22)
        fit(c,x,y+22,140,32,k[3],21,tint,"CENTER")
    end
    U.heading(c,236,402,688,48,"Personal bests")
    for i,b in ipairs(e and e.bests or v.bests) do
        local y,m=450+(i-1)*60,b.match
        rule(c,236,y,688)
        U.statLabel(c,466,y,170,60,b.key,b.label)
        if m then
            U.matchBackground(c,U.map(v,m),236,y,60)
            c.fitHudText(c:label(249,y,208,60,m.map,16,"sky","LEFT",true),16)
            fit(c,648,y,130,60,v.stamp(m.ended),14,"dim")
            c:hit(236,y,688,60,function() v.match(m,e) end,"Open report")
        end
        fit(c,790,y,128,60,b.value,18,m and c.statColors[b.key] or "dim","RIGHT")
    end
    if e then
        U.heading(c,940,402,360,48,"Recorded activity")
    else
        U.tabs(c,940,409,360,{"Reputation","Activity"},v.view.activityTab or 1,function(i)
            v.view.activityTab=i
            v.refresh()
        end)
        if v.view.activityTab~=2 then return standings(c,v) end
    end
    for i,p in ipairs({{"games","Matches",s.n},{"killingBlows","Killing blows",s.k},{"honorableKills","Honor kills",s.hk},
        {"deaths","Deaths",s.d},{"queue","Average queue",v.clock(s.q>0 and s.wait/s.q)},
        {"repGained","Reputation",v.digits(s.repGained)},{"rp","Weekly RP",v.weekly or "—"}}) do
        local y=450+(i-1)*43
        rule(c,940,y,360)
        U.statLabel(c,940,y,160,43,p[1],p[2])
        fit(c,1112,y,182,43,p[3],16,p[3]=="—" and "dim" or c.statColors[p[1]],"RIGHT")
    end
    c:hit(940,450,360,301,nil,e and e.objectives or v.performanceTip)
end
function pages.records(c,v) details(c,v,v.focus) end
function pages.maps(c,v)
    if v.focus then return details(c,v,v.focus) end
    U.toolbar(c,"Compare battlegrounds")
    rates(c,v)
    for i,e in ipairs(v.maps) do
        local x=236+(i-1)*270
        U.mapCard(c,e,x,150,254,602,282,"poster")
        U.mapStats(c,v,e,x,445,e.rates)
        c:hit(x,150,254,446,function(b)
            if b=="RightButton" then v.history(e) else v.map(e) end
        end)
        for j,k in ipairs({{"Average queue",e.queue},{"Marks",v.digits(e.marks)}}) do
            local y=596+(j-1)*43
            local tint=k[2]=="—" and "dim" or j==1 and c.statColors.queue or c.statColors.marks
            c:label(x+14,y,132,43,k[1],14,"sub")
            fit(c,x+150,y,90,43,k[2],17,tint,"RIGHT")
            rule(c,x+14,y+43,226)
        end
        button(c,x+14,701,98,"Reports",function() v.history(e) end)
        button(c,x+122,701,118,"Map details",function() v.map(e) end,true)
    end
end
-- Keep the locator entirely on our own canvas. The native world map runs
-- protected code when shown, even outside combat. Only read Tanaris artwork.
local function tanarisArt()
    if not C_Map or not C_Map.GetMapArtLayers or not C_Map.GetMapArtLayerTextures then return end
    local layers=C_Map.GetMapArtLayers(1446)
    local layer=layers and layers[1]
    if not layer then return end
    local w,h,tw,th=layer.layerWidth,layer.layerHeight,layer.tileWidth,layer.tileHeight
    if w<=0 or h<=0 or tw<=0 or th<=0 then return end
    local cols,rows=math.ceil(w/tw),math.ceil(h/th)
    if cols*rows>128 then return end
    local files=C_Map.GetMapArtLayerTextures(1446,1)
    if not files then return end
    local tiles={}
    for i=1,cols*rows do
        if type(files[i])~="number" or files[i]<=0 then return end
        tiles[i]=files[i]
    end
    return {w=w,h=h,tw=tw,th=th,cols=cols,tiles=tiles}
end

local function questLocation(c)
    frame(c,236,154,1064,592)
    fit(c,260,170,445,36,"Wizzik Dustfizz",22,"sky")
    right(c,710,170,566,36,"Gadgetzan, Tanaris   •   51.8, 27.2",18,"gold")
    local map=P.read(tanarisArt)
    if not map then
        c:label(260,432,1016,36,"Map unavailable",18,"dim","CENTER")
        return
    end
    local scale=math.min(1016/map.w,504/map.h)
    local x,y=768-map.w*scale/2,472-map.h*scale/2
    for i,file in ipairs(map.tiles) do
        local dx,dy=(i-1)%map.cols*map.tw,floor((i-1)/map.cols)*map.th
        local w,h=math.min(map.tw,map.w-dx),math.min(map.th,map.h-dy)
        local tile=c:rect(x+dx*scale,y+dy*scale,w*scale,h*scale,"white",-3)
        tile:SetTexture(file)
        tile:SetTexCoord(0,w/map.tw,0,h/map.th)
    end
    local px,py=x+map.w*scale*.518,y+map.h*scale*.272
    c:art("Disc",px-18,py-18,36,36,"dark",1)
    local pin=c:rect(px-14,py-14,28,28,"white",2)
    pin:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
    pin:SetTexCoord(0,1,0,1)
end

function pages.quests(c,v)
    U.toolbar(c,"Field of Honor     /     "..v.questSummary)
    local showing=v.view.questLocation
    button(c,1094,84,206,showing and "Back to quests" or "Show quest giver",function()
        v.view.questLocation=not showing
        v.refresh()
    end,true,not showing and "Wizzik Dustfizz • Gadgetzan, Tanaris" or nil)
    if showing then return questLocation(c) end
    -- Keep the whole quest chain visible, tightening the rows if more weeks arrive.
    local step=math.min(48,math.floor(600/math.max(1,#v.quests)))
    for i,q in ipairs(v.quests) do
        local y=150+(i-1)*step
        if q.current then
            c:rect(236,y,1064,step,"paper",-5)
            U.corners(c,236,y,1064,step,7)
        elseif i>1 and not v.quests[i-1].current then rule(c,236,y,1064) end
        local status=q.color=="text" and "violet" or q.status=="—" and "dim" or q.color
        c:art("Disc",252,y+floor((step-9)/2),9,9,status)
        c:label(277,y,105,step,"Week "..q.week,15,q.current and "violet" or "dim")
        fit(c,388,y,492,step,q.title,16,q.current and "text" or "sky")
        fit(c,896,y,158,step,q.reward,16,q.reward=="—" and "dim" or c.statColors.rp,"RIGHT")
        fit(c,1070,y,212,step,q.status,14,status,"RIGHT")
        c:hit(236,y,1064,step,function(button)
            v.linkQuest(q,button)
        end)
    end
end

function pages.gear(c,v)
    U.toolbar(c)
    local wishlist=v.scope=="favorites"
    if wishlist then
        local y=v.favoriteUnlocks and 68 or 77
        fit(c,236,y,884,21,v.favoriteCost,15,"sky")
        fit(c,236,y+21,884,21,v.favoriteNeed,15,v.favoriteNeedColor or "sub")
        if v.favoriteUnlocks then fit(c,236,y+42,884,21,v.favoriteUnlocks,14,"violet") end
        if v.favoriteTip then c:hit(236,68,884,63,nil,v.favoriteTip) end
    else
        tabs(c,236,84,600,{"Rank","Honor","Epic sets","Faction"},({ranks=1,honor=2,sets=3,maps=4})[v.scope],
            function(i) v.rewards(({"ranks","honor","sets","maps"})[i]) end)
    end
    if v.scope=="maps" then
        local maps,selected={}
        for i,entry in ipairs(v.maps) do
            maps[i]=entry.name
            if entry.scene==v.rewardScene then selected=i end
        end
        U.dropdown(c,v,852,84,266,maps,selected,function(i) v.selectRewardMap(v.maps[i]) end)
    end
    button(c,1141,84,159,"Reset filters",v.resetFilters)
    for i,f in ipairs(v.filters) do
        local y=150+(i-1)*76
        c:label(236,y,212,22,f.label,14,"sub")
        U.dropdown(c,v,236,y+26,212,f.options,f.selected,f.choose,f.branches)
    end
    c:rect(468,150,1,548,"line")
    c:label(532,150,340,34,"Item",14,"sub")
    c:label(888,150,146,34,"Cost",14,"sub")
    c:label(1040,150,130,34,"Marks",14,"sub")
    right(c,1180,150,110,34,#v.items==1 and "1 item" or #v.items.." items",14,"violet")
    local a,b=U.slice(c,v,"gear",v.items,12)
    for i=a,b do
        local item,y=v.items[i],188+(i-a)*U.itemRowHeight
        local requirement=item.requirement..(item.gain and "   •   "..T.color(item.gain,"mint") or "")
        if item.owned then requirement=c.ownedLabel.." • "..requirement end
        U.itemRow(c,488,y,812,340,item.id,item.name,requirement)
        local edge=#item.components>0 and 1170 or 1252
        U.itemCost(c,888,y+2,edge-888,item)
        for j,id in ipairs(item.components) do c:item(1180+(j-1)*38,y+6,32,id) end
        U.wishlistButton(c,1265,y+6,item,"accent")
    end
    if v.wishlistEmpty then
        U.empty(c,491,378,801,"Your wishlist is empty",
            P.locale=="enUS" and T.color("Open Rewards","accent").." and click the plus beside an item to save it."
                or T.color(P.L("Open Rewards and click the plus beside an item to save it."),"accent"),
            function() v.rewards("ranks") end)
    elseif b<a then
        U.empty(c,491,378,801,"No items in this view","Change or reset your filters.")
    end
end
local outcomeStats={Victory="wins",Death="deaths"}
local function worldResult(c,e,y,marked)
    if e.total then
        local count=c.statText("games",e.total)..(e.total==1 and " encounter" or " encounters")
        fit(c,764,y,144,60,count,15,"sub","RIGHT")
    elseif marked and e.reason and e.result=="—" then
        fit(c,696,y,212,60,e.reason,14,e.reason=="Rival" and "blue" or "timerGold","RIGHT")
    elseif outcomeStats[e.result] then
        c:card(826,y+17,82,26,e.result=="Victory" and "winFill" or "lossFill",-2)
        fit(c,830,y+17,74,26,e.result,15,c.statColors[outcomeStats[e.result]],"CENTER")
    else
        fit(c,764,y,144,60,e.result,14,e.result=="—" and "dim" or "sub","RIGHT")
    end
end
function pages.world(c,v)
    U.toolbar(c)
    U.search(c,v,940,84,360,"Search players")
    tabs(c,236,84,475,v.worldTabs,v.worldTab,v.world)
    if v.filtered then button(c,723,84,153,"All players",function() v.world(1) end) end
    local a,b=U.slice(c,v,"world",v.enemies,9)
    local pick
    for i=a,b do
        local r=v.enemies[i]
        if v.view.enemy==r.guid and v.view.at==r.at then pick=r; break end
    end
    pick=pick or v.enemies[a]
    local marked=v.worldTab==2
    for i=a,b do
        local e,y=v.enemies[i],150+(i-a)*61
        if e==pick then c:card(236,y,688,60,"paper",-5) end
        c:rect(248,y+13,3,34,e.color,-2)
        local nameTint=v.worldTab==1 and e.reason and "red" or "sky"
        local name=fit(c,264,y+6,184,26,e.name,16,nameTint,nil,true)
        fit(c,264,y+32,184,22,e.identity,14,"sub")
        local place=fit(c,464,y+6,marked and 216 or 284,26,e.zone,15,e.zone=="—" and "dim" or "sub")
        c:label(464,y+32,216,22,e.when,13,"dim")
        worldResult(c,e,y,marked)
        local tip=e.tip
        if place:IsTruncated() then tip=(tip or e.name).."|n"..e.zone end
        if not tip and name:IsTruncated() then tip=e.name end
        c:hit(236,y,688,60,function() v.view.enemy,v.view.at=e.guid,e.at; v.refresh() end,tip)
        rule(c,236,y+60,688)
    end
    if not pick and v.worldTab==3 and v.query=="" then
        return U.empty(c,236,370,1064,"No rivals yet","Select a player in Encounters and choose Rival under Kill on Sight.")
    end
    if not pick then return U.empty(c,236,370,1064,"No players found","Check your search or switch lists.") end
    frame(c,940,150,360,548)
    fit(c,960,166,320,32,pick.name,21,pick.color=="text" and "sky" or pick.color,nil,true)
    local summary=pick.total and c.statText("wins",pick.wins)..(pick.wins==1 and " win" or " wins")
        .."   /   "..c.statText("deaths",pick.deaths)..(pick.deaths==1 and " death" or " deaths")
    fit(c,960,198,320,24,summary or pick.identity,15,"sub")
    button(c,960,236,320,"View encounters",pick.encounters,true)
    rule(c,960,286,320)
    c:label(960,294,320,34,"Kill on Sight",18,"sky")
    for i,t in ipairs(v.reasons) do
        local y=336+(i-1)*38
        local selected=pick.reason==t
        c:card(960,y,320,31,selected and "active" or "raised",-2)
        if selected then c:icon("Check",973,y+8,15,"accent") end
        fit(c,992,y,256,31,t,14,selected and "violet" or "sub","CENTER")
        c:hit(960,y,320,31,function() pick.mark(t) end)
    end
    if pick.reason then
        c:card(960,644,320,34,"lossFill",-2)
        U.mid(c,960,644,320,34,"Remove mark",15,"red")
        c:hit(960,644,320,34,function() pick.mark(nil) end)
    end
end
local function settingSwitch(c,r,edge,center,large)
    local height=large and 26 or 20
    local x,y=edge-2*height,center-height/2
    local tint=not r.change and "disabled" or r.on and "mint" or "dim"
    right(c,x-50,center-12,40,24,r.value,large and 16 or 14,tint)
    c:art("Card",x,y,2*height,height,not r.change and "disabledTrack" or r.on and "primary" or "track",-2)
    c:art("Disc",x+3+(r.on and height or 0),y+3,height-6,height-6,r.change and "white" or "disabled",0)
end

local function settingMaster(c,r,asset)
    local active=r.change and r.on
    frame(c,488,150,812,72,active and "active" or "raised",active and "soft" or "track")
    c:rect(488,164,4,44,active and "accent" or "inactive",-4)
    c:icon(asset,507,173,26,active and "violet" or "disabled")
    local title=fit(c,550,157,586,31,r.label,20,r.change and "text" or "disabled")
    local detail=fit(c,550,188,586,24,r.disabled or r.detail,14,"sub")
    settingSwitch(c,r,1280,186,true)
    local tip=(not r.change or title:IsTruncated() or detail:IsTruncated()) and r.label.."|n"..(r.disabled or r.detail) or nil
    c:hit(488,150,812,72,r.change,tip)
end

local function settingRow(c,r,x,y,w,h,compact)
    local center=y+floor(h/2)
    local edge=x+w-(r.play and 46 or 0)
    local labelEnd=edge-100
    local valueLeft
    local tint=r.change and "sky" or "disabled"
    if r.on~=nil then
        settingSwitch(c,r,edge,center)
    else
        local width=r.cycle and 138 or 110
        valueLeft=edge-width
        labelEnd=valueLeft-12
        c:card(valueLeft,center-15,width,30,not r.change and "disabledFill" or r.cycle and "raised" or "active",-3)
        local valueTint=r.change and "violet" or "disabled"
        if r.cycle then
            c:icon("Left",valueLeft+8,center-6,12,r.change and "accent" or "disabled")
            c:icon("Right",edge-20,center-6,12,r.change and "accent" or "disabled")
            fit(c,valueLeft+22,center-14,width-44,28,r.value,14,valueTint,"CENTER")
        else
            fit(c,valueLeft+6,center-14,width-12,28,r.value,14,valueTint,"CENTER")
        end
    end
    if r.here then
        local marker=r.change and "mint" or "disabled"
        c:art("Disc",x-16,center-3,6,6,marker)
        right(c,labelEnd-73,center-10,73,20,"Current",13,marker)
        labelEnd=labelEnd-78
    end
    local title=fit(c,x,compact and y or center-23,labelEnd-x,compact and h or 24,r.label,compact and 15 or 16,tint)
    local detail
    if not compact then detail=fit(c,x,center+1,labelEnd-x,22,r.detail,14,r.change and "dim" or "disabled") end
    local tip
    if not r.change or compact or title:IsTruncated() or detail:IsTruncated() then
        tip=r.label.."|n"..(r.disabled or r.detail)
        if r.change and r.cycle then tip=tip.."|nLeft-click for next. Right-click for previous." end
    end
    if r.change and r.cycle then
        c:hit(x-8,y,valueLeft-x+8,h,r.change,tip)
        c:hit(valueLeft,y,28,h,function() r.change("RightButton") end,"Previous value")
        c:hit(valueLeft+28,y,edge-valueLeft-28,h,r.change,tip)
    else
        c:hit(x-8,y,edge-x+8,h,r.change,tip)
    end
    if r.play then icon(c,x+w-31,center-15,"Play",r.play,"Play sample") end
end

local function settingSection(c,s,x,y,w)
    local compact=s.column~=nil
    local grid=s.column=="grid"
    local header=s.hint and 56 or 42
    local step=compact and 48 or 54
    local count=grid and math.ceil(#s.rows/2) or #s.rows
    local h=header+step*count+4
    local control=s.control
    local enabled=control and control.change
    for _,r in ipairs(s.rows) do enabled=enabled or r.change end
    c:card(x,y,w,h,enabled and "card" or "faint",-6)
    c:icon(s.icon,x+16,y+13,16,enabled and "accent" or "disabled")
    fit(c,x+42,y+(s.hint and 7 or 2),w-(control and 150 or 58),s.hint and 26 or 38,control and control.label or s.title,17,enabled and "violet" or "disabled")
    if s.hint then fit(c,x+42,y+33,w-56,20,s.disabled or s.hint,13,enabled and "dim" or "disabled") end
    if control then
        settingSwitch(c,control,x+w-16,y+21)
        c:hit(x,y,w,header,control.change,control.label.."|n"..(control.disabled or control.detail))
    end
    rule(c,x+16,y+header,w-32)
    -- Keep children inset under the heading even when a parent is off.
    local top=y+header
    if control then c:rect(x+23,top+10,2,step*count-20,s.rows[1].change and "soft" or "track",-3) end
    for i,r in ipairs(s.rows) do
        local col=grid and (i-1)%2 or 0
        local line=grid and floor((i-1)/2) or i-1
        local left=x+58+col*w/2
        local width=(grid and w/2 or w)-74
        if line>0 then rule(c,left,top+line*step,width) end
        settingRow(c,r,left,top+line*step,width,step,compact)
    end
    return y+h+14
end

function pages.settings(c,v)
    U.toolbar(c)
    local page=v.groups[v.group]
    c:icon("Settings",236,91,20,"accent")
    fit(c,268,84,245,34,"Settings",21,"text")
    right(c,518,84,144,34,"Language",15,"sub")
    U.dropdown(c,v,676,84,216,P.languageMenu())
    button(c,904,84,192,"Replay tutorial",function() v.run("tutorial") end,false)
    button(c,1108,84,192,"Edit HUD",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true)
    c:rect(468,150,1,548,"line")
    for i,g in ipairs(v.groups) do
        local y=150+(i-1)*44
        if i==v.group then
            c:card(236,y,212,40,"active",-6)
            c:rect(236,y+9,3,22,"accent",-4)
        end
        c:icon(g.icon,249,y+12,15,"accent")
        fit(c,276,y,160,40,g.title,16,i==v.group and "text" or "sub")
        c:hit(236,y,212,40,function() v.settings(i) end)
    end
    rule(c,236,520,212)
    fit(c,236,538,154,26,"Dashboard scale",16,"sky")
    local percent=right(c,390,538,58,26,v.dashboardPercent.."%",16,"violet")
    c:percentSlider(236,572,212,50,v.dashboardLimit,v.dashboardPercent,percent,v.setDashboardScale)
    c:label(236,604,96,20,"50%",13,"dim")
    right(c,352,604,96,20,v.dashboardLimit.."%",13,"dim")
    button(c,236,644,212,"Reset to 100%",function() v.setDashboardScale(100) end,false,
        "Restore the default dashboard size. HUD panels keep their own scale.")
    if v.master then settingMaster(c,v.master,page.icon) end
    local left=v.master and 236 or 150
    local other=left
    for _,s in ipairs(v.sections) do
        if s.column=="left" then left=settingSection(c,s,488,left,399)
        elseif s.column=="right" then other=settingSection(c,s,901,other,399)
        else
            left=settingSection(c,s,488,math.max(left,other),812)
            other=left
        end
    end
    rule(c,208,710,1120)
    local help=v.group==8 and "Reports open in a window where you can copy the text."
        or v.group==6 and "Use the play buttons to preview sounds without changing your settings."
        or "Changes are saved automatically."
    for _,r in ipairs(v.options) do
        if r.cycle and r.change then help="Click a value to cycle forward. Right-click to cycle back." break end
        if r.disabled then help="Hover over a greyed-out setting to see how to enable it." end
    end
    fit(c,488,726,812,31,help,14,"dim")
end

function pages.characters(c,v)
    local rows=v.characters
    U.toolbar(c)
    c:label(236,84,1064,34,"View the battles and rewards of a saved character.",15,"dim")
    local a,b=U.slice(c,v,"selection",rows,15)
    for i=a,b do
        local p,x,y=rows[i],236+(i-a)%3*360,150+floor((i-a)/3)*112
        local on=p.active or p.selected
        local bg=on and "paper" or "card"
        frame(c,x,y,344,96,bg,on and "soft" or "track")
        U.portrait(c,x+12,y+12,72,p,bg)
        local left=x+100
        local name=fit(c,left,y+19,198,30,p.name or p.title,22,on and "violet" or "sky",nil,p.name~=nil)
        local class=fit(c,left,y+51,104,22,p.className or "Class unknown",14,p.classColor or "dim")
        local classWidth=math.min(104,math.ceil(class:GetStringWidth())+2)
        class:SetWidth(classWidth)
        local trophy=left+classWidth+14
        c:icon("Ranks",trophy,y+55,14,p.rank and "mint" or "dim")
        fit(c,trophy+20,y+51,66,22,"Rank "..(p.rank or "—"),14,p.rank and c.statColors.rp or "dim")
        c:icon(on and "Check" or "Right",x+310,y+41,14,"accent")
        c:hit(x,y,344,96,p.choose,name:IsTruncated() and p.name or nil)
    end
end
