local _,D=...
local U,pages=D.ui,D.pages
local right,button,icon,tabs=U.right,U.button,U.icon,U.tabs
local rule,frame,metric,cover=U.rule,U.frame,U.metric,U.cover
local floor,fit=math.floor,U.fit

local function rates(c,v)
    button(c,1099,84,201,v.queued and "Including queues" or "Battle time only",v.toggleQueue,false,
        "Click to switch hourly rates. Queue rates require known wait times.")
end
local function details(c,v,e)
    local s=e and e.summary or v.s
    local stats=e or v
    local pace=v.queued and s.farm or s
    local title=e and e.name or v.name.."    /    Rank "..(v.rank or "—")
    U.toolbar(c,title)
    button(c,913,84,174,"Match library",function() v.history(e) end)
    rates(c,v)
    U.landscape(c,e,236,150,688,244,10)
    if e then
        fit(c,264,172,430,26,e.faction or "Reputation",15,"sky")
        fit(c,264,202,430,38,e.tier or "Standing unavailable",26,"white")
        c:bar(264,254,320,6,e.rep,"soft")
        fit(c,264,270,430,26,(e.amount or "").."    •    "..v.digits(e.marks).." marks",15,"white")
        c:hit(236,150,688,162,nil,e.detail)
        button(c,264,330,170,"Faction rewards",function() v.rewards("maps",e) end,true,nil,38)
        button(c,446,330,146,"All maps",function() v.map() end,false,nil,38)
    else
        fit(c,264,175,450,38,v.goal.progress,24)
        fit(c,264,215,450,26,v.goal.estimate or v.goal.reward or "",15,"sub")
        c:bar(264,254,320,6,U.pct(v),"accent")
        fit(c,264,270,430,26,v.digits(v.honor).." honor    •    "..v.digits(v.rp).." RP",15)
        c:hit(236,150,688,162,nil,v.rankTip)
        button(c,264,330,150,"Rank gear",function() v.rewards("ranks") end,true,nil,38)
        button(c,426,330,162,"Weekly quests",function() v.go("quests") end,false,nil,38)
    end
    frame(c,940,150,360,244,"card")
    c:rect(1120,170,1,204,"line")
    for i,k in ipairs({{stats.lifetime and "Lifetime games" or "Battles",stats.games},{"Win rate",stats.rate},
        {"Wins",stats.wins,"mint"},{"Losses",stats.losses,"red"},{"Honor / hour",v.digits(pace.hour)},{"RP / hour",v.digits(pace.rpHour)}}) do
        metric(c,960+(i-1)%2*180,171+floor((i-1)/2)*74,140,k[1],k[2],k[3])
    end
    c:label(236,402,688,48,"Personal bests",20)
    for i,b in ipairs(e and e.bests or v.bests) do
        local y,m=450+(i-1)*60,b.match
        rule(c,236,y,688)
        fit(c,236,y,140,60,b.label,15,"sub")
        if m then
            cover(c,U.map(v,m),390,y+14,64,32,5)
            fit(c,466,y,170,60,m.map,15)
            fit(c,648,y,130,60,v.stamp(m.ended),14,"dim")
            c:hit(236,y,688,60,function() v.match(m,e) end,"Open report")
        end
        fit(c,790,y,128,60,b.value,16,"accent","RIGHT")
    end
    c:label(940,402,360,48,"Recorded activity",20)
    for i,p in ipairs({{"Matches",s.n},{"Final blows",s.k},{"Honor kills",s.hk},{"Deaths",s.d},
        {"Average queue",v.clock(s.q>0 and s.wait/s.q)},{"Reputation",v.digits(s.repGained)},{"Weekly RP",v.weekly or "—"}}) do
        local y=450+(i-1)*43
        rule(c,940,y,360)
        c:label(940,y,160,43,p[1],15,"sub")
        fit(c,1112,y,182,43,p[2],15,nil,"RIGHT")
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
        end,U.mapTip(v,e).."|nMap details • Right-click for history")
        for j,k in ipairs({{"Average queue",e.queue},{"Marks",v.digits(e.marks)}}) do
            local y=596+(j-1)*43
            c:label(x+14,y,132,43,k[1],14,"dim")
            right(c,x+150,y,90,43,k[2],15)
            rule(c,x+14,y+43,226)
        end
        button(c,x+14,701,98,"Reports",function() v.history(e) end)
        button(c,x+122,701,118,"Map details",function() v.map(e) end,true,e.detail)
    end
end
local questFilters={"Open & current","Current only","Completed","All quests"}
local function questFilter(v)
    return v.view.questFilter or (v.offline and 4 or 1)
end
function U.questControls(c,v)
    U.dropdown(c,v,804,15,164,questFilters,questFilter(v),function(i)
        v.view.questFilter=i
        v.resetPages()
    end)
    button(c,980,15,157,"Show quest giver",v.questMap,true,"Wizzik Dustfizz • Gadgetzan, Tanaris")
end
local questOrder={current=1,open=2,unknown=3,completed=4}
local function questRows(v)
    local filter,query=questFilter(v),v.query:lower()
    local rows={}
    for _,q in ipairs(v.quests) do
        local show=filter==4 or filter==1 and (q.state=="open" or q.state=="current")
            or filter==2 and q.state=="current" or filter==3 and q.state=="completed"
        if show and (query=="" or ("Week "..q.week.." "..q.title):lower():find(query,1,true)) then
            rows[#rows+1]=q
        end
    end
    -- Keep the quest featured on Now first, followed by any other quests in the log.
    table.sort(rows,function(a,b)
        if a.current~=b.current then return a.current==true end
        if a.state~=b.state then return questOrder[a.state]<questOrder[b.state] end
        return a.week<b.week
    end)
    return rows
end
function pages.quests(c,v)
    local rows=questRows(v)
    if #rows==0 then
        local hint=v.query~="" and "Try another search or quest filter." or v.questSummary
        return U.empty(c,236,362,1064,"No quests in this view",hint)
    end
    local a,b,prev,more=v.slice("quests",rows,10)
    if prev or more then U.pager(c,1117,740,#rows,a,b,prev,more) end
    for i=a,b do
        local q,y=rows[i],84+(i-a)*65
        -- At 64 units the shared card renderer uses fixed-size rounded corners.
        if q.current then c:card(236,y,1064,64,"paper",-5)
        elseif i>a and not rows[i-1].current then rule(c,236,y,1064) end
        c:art("Disc",252,y+28,9,9,q.color)
        c:label(277,y,105,64,"Week "..q.week,15,q.current and "accent" or "dim")
        fit(c,388,y,492,64,q.title,15)
        fit(c,896,y,158,64,q.reward,15,"accent","RIGHT")
        fit(c,1070,y,212,64,q.state=="open" and "Not in log" or q.status,14,q.color,"RIGHT")
        c:hit(236,y,1064,64,v.questMap,q.title.."|n"..q.status.."|nShow quest giver")
    end
end

function pages.gear(c,v)
    U.toolbar(c)
    tabs(c,236,84,600,{"Rank","Honor","Epic sets","Wishlist","Faction"},({ranks=1,honor=2,sets=3,favorites=4,maps=5})[v.scope],
        function(i) v.rewards(({"ranks","honor","sets","favorites","maps"})[i]) end)
    button(c,1141,84,159,"Reset filters",v.resetFilters)
    for i,f in ipairs(v.filters) do
        local y=150+(i-1)*68
        c:label(236,y+6,200,22,f.label,13,"dim")
        fit(c,236,y+28,186,30,f.value,15)
        c:icon("Right",432,y+37,12,"dim")
        rule(c,236,y+67,212)
        c:hit(236,y,212,67,f.change,f.tip)
    end
    button(c,236,654,212,"View wishlist",function() v.rewards("favorites") end,false,v.favoriteTip)
    c:rect(468,150,1,548,"line")
    fit(c,488,150,812,34,v.favoriteCost,16,"accent")
    c:hit(488,150,812,34,nil,v.favoriteTip)
    local a,b=U.slice(c,v,"gear",v.items,12)
    for i=a,b do
        local item,y=v.items[i],188+(i-a)*U.itemRowHeight
        local requirement=item.requirement..(item.gain and "   •   "..item.gain or "")
        U.itemRow(c,488,y,812,340,item.id,item.name,requirement)
        local edge=#item.components>0 and 1170 or 1252
        fit(c,888,y+2,edge-888,21,item.price,14)
        fit(c,888,y+23,edge-888,18,item.short or item.slot or "",13,item.short and "red" or "dim")
        c:hit(522,y,edge-522,U.itemRowHeight,nil,item.tip)
        for j,id in ipairs(item.components) do c:item(1180+(j-1)*38,y+6,32,id) end
        icon(c,1265,y+6,item.saved and "Check" or "Plus",item.favorite,item.saved and "Remove from wishlist" or "Add to wishlist",item.saved and "accent" or "sub")
    end
    if b<a then U.empty(c,491,378,801,"No items in this view","Change the filters or save items using the plus button.") end
end
function pages.world(c,v)
    U.toolbar(c)
    tabs(c,236,84,475,v.worldTabs,v.worldTab,v.world)
    if v.filtered then button(c,723,84,153,"All players",function() v.world(1) end) end
    local a,b=U.slice(c,v,"world",v.enemies,9)
    local pick
    for i=a,b do
        local r=v.enemies[i]
        if v.view.enemy==r.guid and v.view.at==r.at then pick=r; break end
    end
    pick=pick or v.enemies[a]
    for i=a,b do
        local e,y=v.enemies[i],150+(i-a)*61
        if e==pick then c:card(236,y,688,60,"paper",-5) end
        c:rect(248,y+13,3,34,e.color,-2)
        fit(c,264,y+6,184,26,e.name,15,e.reason and "red" or "text")
        fit(c,264,y+32,184,22,e.identity,13,"dim")
        fit(c,464,y+6,284,26,e.zone,15)
        c:label(464,y+32,284,22,e.when,13,"dim")
        fit(c,764,y,144,60,e.total and e.total.." encounters" or e.result,15,"sub","RIGHT")
        c:hit(236,y,688,60,function() v.view.enemy,v.view.at=e.guid,e.at; v.refresh() end,e.tip)
        rule(c,236,y+60,688)
    end
    if not pick then return U.empty(c,236,370,1064,"No players found","Check your search or switch lists.") end
    frame(c,940,150,360,548)
    fit(c,960,166,320,32,pick.name,19)
    fit(c,960,198,320,24,pick.total and pick.wins.." wins   /   "..pick.deaths.." deaths" or pick.identity,14,"dim")
    button(c,960,236,320,"View encounters",pick.encounters,true)
    rule(c,960,286,320)
    c:label(960,294,320,34,"Kill on Sight",19)
    for i,t in ipairs(v.reasons) do
        local y=336+(i-1)*38
        button(c,960,y,320,t,function() pick.mark(t) end,pick.reason==t,t,31)
    end
    if pick.reason then button(c,960,644,320,"Remove mark",function() pick.mark(nil) end) end
end
function pages.settings(c,v)
    U.toolbar(c)
    c:label(236,84,800,34,"Choose a setting to change it. Right-click to cycle back.",15,"dim")
    button(c,1108,84,192,"Edit HUD",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true)
    c:rect(468,150,1,548,"line")
    for i,g in ipairs(v.groups) do
        local y=150+(i-1)*44
        if i==v.group then c:card(236,y,212,40,"active",-6) end
        c:icon(g.icon,249,y+12,15,i==v.group and "accent" or "dim")
        fit(c,276,y,160,40,g.title,15,i==v.group and "accent" or "text")
        c:hit(236,y,212,40,function() v.settings(i) end)
    end
    rule(c,236,524,212)
    for i,t in ipairs({"Battle HUD","Battle alerts","Threat tracker"}) do
        button(c,236,554+(i-1)*50,212,"Edit "..t,function() v.edit(i) end)
    end
    local a,b=U.slice(c,v,"settings",v.options,9)
    for i=a,b do
        local r,y=v.options[i],150+(i-a)*61
        fit(c,488,y+6,490,26,r.label,15)
        fit(c,488,y+32,490,22,r.detail,14,"dim")
        local edge=r.play and 1248 or 1300
        if r.on~=nil then
            c:art("Card",edge-43,y+20,42,21,r.on and "primary" or "track",-2)
            c:art("Disc",edge-(r.on and 19 or 40),y+23,15,15,"white")
        end
        fit(c,994,y,edge-994-(r.on~=nil and 57 or 4),60,r.value,15,r.change and "accent" or "sub","RIGHT")
        c:hit(488,y,edge-488,60,r.change,r.label.."|n"..r.detail.."|n"..r.value)
        if r.play then icon(c,1265,y+15,"Play",r.play,"Play sample") end
        rule(c,488,y+60,812)
    end
end

local function selection(c,v)
    local profiles=v.page=="characters"
    local rows=profiles and v.characters or v.designs
    U.toolbar(c)
    c:label(236,84,1064,34,profiles and "View the battles and rewards of a saved character." or "Switch outside combat. Matches and settings are shared.",15,"dim")
    local a,b=U.slice(c,v,"selection",rows,15)
    for i=a,b do
        local p,x,y=rows[i],236+(i-a)%3*360,150+floor((i-a)/3)*112
        local on=p.active or p.selected
        frame(c,x,y,344,96,on and "paper" or "card",on and "soft" or "track")
        c:icon(p.icon or "Characters",x+19,y+36,23,on and "accent" or "sub")
        fit(c,x+58,y+18,234,32,p.name or p.title,17)
        fit(c,x+58,y+50,266,26,p.caption or (on and "Viewing profile" or "Switch character"),14,"dim")
        c:icon(on and "Check" or "Right",x+310,y+27,14,"accent")
        c:hit(x,y,344,96,p.choose)
    end
end
pages.characters,pages.designs=selection,selection
