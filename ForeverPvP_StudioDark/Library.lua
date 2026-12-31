local _,D=...
local U,pages=D.ui,D.pages
local mid,right,icon,button,tabs=U.mid,U.right,U.icon,U.button,U.tabs
local frame,rule,cover,save=U.frame,U.rule,U.cover,U.save
local fit=U.fit

-- An ID refers to a position in the complete character log. Never assign
-- new IDs when the user narrows a period, searches or changes the sort.
local source,ids
local function code(v,m)
    if source~=v.s then
        source,ids=v.s,{}
        local prefix={}
        for _,e in ipairs(v.maps) do prefix[e.name]=U.prefix(e) end
        for i,k in ipairs(v.s.matches) do ids[k]=(prefix[k.map] or "BG").."-"..(v.matchCount+1-i) end
    end
    return ids[m] or "—"
end
local function hint(v,m)
    return code(v,m).."    •    "..v.stamp(m.ended).."|n"..v.clock(m.wait).." queue    •    "..v.clock(m.duration).." elapsed|nOpen battle report"
end
local function matchStat(c,x,y,w,key,value,unit)
    local missing=value=="—"
    if unit and not missing then value=value.." "..unit end
    fit(c,x,y,w,43,value,15,missing and "dim" or c.statColors[key],"RIGHT")
end
function U.row(c,v,y,m,open)
    rule(c,236,y,1064)
    U.matchBackground(c,U.map(v,m),236,y,43)
    fit(c,249,y,208,43,m.map,15)
    fit(c,479,y,86,43,code(v,m),13,"dim")
    U.outcome(c,576,y+9,m)
    local units=v.page~="history"
    matchStat(c,671,y,109,"killingBlows",v.digits(m.killingBlows),units and "KB")
    matchStat(c,788,y,127,"honorGained",v.honorText(m),units and "honor")
    matchStat(c,921,y,98,"rp",v.digits(m.rp),units and "RP")
    fit(c,1027,y,82,43,v.clock(m.duration),14,"sub","RIGHT")
    fit(c,1124,y,123,43,v.stamp(m.ended),14,"dim","RIGHT")
    c:hit(236,y,1024,43,open,hint(v,m))
    save(c,v,1267,y+6,m)
end

local function filtered(v)
    local query,view=v.query:lower(),v.view
    local order=view.sort or 1
    if not view.saved and order==1 and query=="" then return v.matches end
    local rows={}
    for _,m in ipairs(v.matches) do
        if not view.saved or m.bookmarked then
            local outcome=m.result=="Win" and "win victory" or m.result=="Loss" and "loss defeat" or m.result or "partial"
            if query=="" or (code(v,m).." "..m.map.." "..outcome.." "..v.stamp(m.ended)):lower():find(query,1,true) then
                rows[#rows+1]=m
            end
        end
    end
    if order>1 then
        table.sort(rows,function(a,b)
            if order==2 then return a.ended<b.ended end
            local x,y=a.duration,b.duration
            if order==4 then x,y=a.honorGained or a.matchHonor,b.honorGained or b.matchHonor end
            if x==y then return a.ended>b.ended end
            return (x or -1)>(y or -1)
        end)
    end
    return rows
end

local function open(v,rows,i)
    return function()
        -- Keep just references for report navigation, including cross-map
        -- results from a filtered collection. Back restores the library.
        v.match(rows[i],v.focus,{sequence=rows,at=i,saved=v.view.saved})
    end
end
local function statHeading(c,x,y,width,key,title)
    local w=width-22
    local label=fit(c,x+22,y,w,34,title,13,"sub","RIGHT")
    local left=x+w-math.min(w,math.ceil(label:GetStringWidth()))
    c:icon(c.statIcons[key],left,y+10,14,c.statColors[key])
end
local function list(c,v,rows,a,b)
    c:rect(236,150,1064,34,"nav")
    c:label(249,150,208,34,"Battleground",13,"dim")
    c:label(479,150,89,34,"ID",13,"dim")
    mid(c,576,150,73,34,"Result",13,"dim")
    statHeading(c,671,150,109,"killingBlows","Final blows")
    statHeading(c,788,150,127,"honorGained","Honor")
    statHeading(c,921,150,98,"rp","RP")
    right(c,1027,150,82,34,"Duration",13,"dim")
    right(c,1124,150,123,34,"Played",13,"dim")
    for i=a,b do U.row(c,v,184+(i-a)*43,rows[i],open(v,rows,i)) end
end

function pages.history(c,v)
    local view=v.view
    tabs(c,236,84,300,v.results,v.result,v.setResult)
    local maps,selected={"All battlegrounds"},1
    for i,e in ipairs(v.maps) do
        maps[i+1]=e.name
        if e==v.focus then selected=i+1 end
    end
    U.dropdown(c,v,548,84,198,maps,selected,function(i) v.filterMap(v.maps[i-1]) end)
    local orders={"Newest first","Oldest first","Longest first","Highest honor"}
    U.search(c,v,758,84,202,"Map, date, result or ID")
    U.dropdown(c,v,972,84,165,orders,view.sort or 1,function(i)
        view.sort=i
        v.resetPages()
    end)
    button(c,1149,84,151,"Reset filters",function() v.history(nil,{saved=view.saved}) end)
    U.toolbar(c)
    local rows=filtered(v)
    local a,b=U.slice(c,v,"list",rows,12)
    if #rows==0 then
        U.empty(c,236,342,1064,view.saved and "No bookmarks in this view" or "No matches in this view",
            view.saved and "Use the bookmark beside any match to save it." or "Try another search, period or result.")
    else
        list(c,v,rows,a,b)
    end
    button(c,236,726,148,"Export CSV",function() v.run("export") end,false,"Export all recorded matches")
    c:label(400,726,669,34,#rows.." matching   /   "..v.periods[v.period].."     •     Select a match for the full report",14,"dim")
end

local columns={{"killingBlows","KB",64},{"honorableKills","HK",68},{"deaths","Deaths",82},
    {"damageDone","Damage",108},{"healingDone","Healing",108},{"honorGained","Honor",90}}
local function roster(c,v)
    tabs(c,236,266,300,v.teams,v.team,v.setTeam)
    local a,b,prev,more=v.slice("roster",v.roster,10)
    U.pager(c,791,268,#v.roster,a,b,prev,more)
    local function row(y,r)
        local h,size=r and 40 or 34,r and 15 or 13
        fit(c,248,y,182,h,r and r.name or "Player",size,r and (r.faction==1 and "blue" or "red") or "dim")
        local x=442
        for _,col in ipairs(columns) do
            local key=col[1]
            if r then
                local value=r[key]
                fit(c,x,y,col[3],h,v.digits(value),size,value==nil and "dim" or c.statColors[key],"RIGHT")
            else
                statHeading(c,x,y,col[3],key,col[2])
            end
            x=x+col[3]
        end
    end
    c:rect(236,316,738,34,"nav")
    row(316)
    for i=a,b do
        local y,r=350+(i-a)*40,v.roster[i]
        rule(c,236,y,738)
        row(y,r)
        c:hit(236,y,738,40,nil,r.tip)
    end
    if #v.roster==0 then mid(c,236,436,738,60,"No scoreboard saved for this team",18,"dim") end
end
-- Saved inventory indices distinguish both rings, trinkets and weapon hands
-- even when the item cache is cold or an intervening slot was empty.
local slotNames={"Head","Neck","Shoulders","Shirt","Chest","Waist","Legs","Feet","Wrists","Hands",
    "Ring 1","Ring 2","Trinket 1","Trinket 2","Back","Main hand","Off hand","Ranged","Tabard"}
local function equipment(c,v)
    local items=v.loadout
    if #items==0 then
        mid(c,236,431,738,50,"No equipment saved",18,"dim")
        return
    end
    c:label(236,266,480,34,"Equipped at entry",19)
    local width=#items>10 and 357 or 738
    for i,item in ipairs(items) do
        local x=236+(i>10 and width+24 or 0)
        local y=316+(i-1)%10*U.itemRowHeight
        local click,tip=U.itemRow(c,x,y,width,width-48,item.key,nil,slotNames[item.slot],width-180)
        local level=v.itemLevel(item.key)
        right(c,x+width-132,y+23,128,18,"Item level  "..(level or "—"),13,"accent")
        c:hit(x+34,y,width-34,U.itemRowHeight,click,tip)
    end
end
function pages.match(c,v)
    local m=v.m
    if not m then return U.empty(c,236,352,1064,"No report selected","Open a battle from the library.") end
    local view=v.view
    local e=U.map(v,m)
    local seq=view.sequence or v.matches
    local at=view.at
    if not at then for i,r in ipairs(seq) do if m==r then at=i; break end end end
    local function jump(delta)
        local i=at and at+delta
        if not i or not seq[i] then return end
        return function() v.match(seq[i],v.focus,{sequence=seq,at=i,tab=view.tab,saved=view.saved}) end
    end
    cover(c,e,236,84,152,96,10)
    fit(c,408,94,460,40,m.map,26)
    fit(c,408,136,550,28,code(v,m).."    /    "..v.stamp(m.ended).."    /    "..v.clock(m.duration).." elapsed",15,"dim")
    U.outcome(c,901,102,m)
    tabs(c,236,200,480,{"Scoreboard","Timeline","Equipment"},view.tab or 1,function(i) view.tab=i; v.refresh() end)
    icon(c,899,202,"Left",jump(-1),"Previous match")
    icon(c,943,202,"Right",jump(1),"Next match")
    rule(c,236,250,738)
    if view.tab==2 then
        local a,b,prev,more=v.slice("events",v.timeline,10)
        U.pager(c,791,268,#v.timeline,a,b,prev,more)
        c:label(236,266,480,34,"Battle events",19)
        for i=a,b do
            local r,y=v.timeline[i],316+(i-a)*43
            rule(c,236,y,738)
            c:label(248,y,88,43,r.when,14,"accent")
            fit(c,348,y,614,43,r.text,15)
            c:hit(236,y,738,43,nil,r.text)
        end
        if b<a then mid(c,236,431,738,50,"No events recorded",18,"dim") end
    elseif view.tab==3 then equipment(c,v)
    else roster(c,v) end
    frame(c,990,84,310,668,"faint")
    c:label(1010,100,210,34,"Properties",19)
    save(c,v,1250,102,m)
    rule(c,1010,146,270)
    local fields={{"Result",m.result},{"Duration",v.clock(m.duration)},{"Queue",v.clock(m.wait)},
        {"Final blows",m.killingBlows,"killingBlows"},{"Honor kills",m.honorableKills,"honorableKills"},
        {"Deaths",m.deaths,"deaths"},{"Damage",m.damageDone,"damageDone"},{"Healing",m.healingDone,"healingDone"},
        {"Honor",v.honorText(m),"honorGained"},{"Rank points",m.rp,"rp"},{"Reputation",m.repGained,"repGained"}}
    for i,p in ipairs(fields) do
        local y=154+(i-1)*38+(i>=4 and 12 or 0)+(i>=9 and 12 or 0)
        if i==4 or i==9 then rule(c,1010,y-6,270) end
        local key=p[3]
        local value=type(p[2])=="number" and v.digits(p[2]) or p[2] or "—"
        local tint=key and c.statColors[key] or "text"
        if key then c:icon(c.statIcons[key],1010,y+12,14,tint) end
        c:label(key and 1032 or 1010,y,key and 102 or 124,38,p[1],14,key and "sub" or "dim")
        fit(c,1142,y,138,38,value,15,value=="—" and "dim" or tint,"RIGHT")
    end
    fit(c,1010,601,270,27,"Hover for rewards and objectives",13,"dim")
    c:hit(1006,154,278,474,nil,v.matchTip)
    button(c,1010,652,270,"Map details",function() v.map(e) end)
    button(c,1010,698,270,"Back to previous view",v.back,true)
end
