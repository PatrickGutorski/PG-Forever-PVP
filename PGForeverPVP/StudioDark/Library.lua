local _,P=...
local T=P.UI.tooltip
local D=P.studio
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
    local id=v.page=="history" and "  •  "..code(v,m) or ""
    local units=v.page~="history" and "|nKB = Killing blows    •    RP = Rank points" or ""
    return m.map..id.."|n"..v.stamp(m.ended)
        .."|n"..T.field("Queue",v.clock(m.wait),"queue").."|n"..T.field("Duration",v.clock(m.duration),"duration")
        ..units..T.action("Open battle report")
end
local statTips={
    killingBlows="Killing blows (KB)|nEnemy players you dealt the last hit to.",
    honorableKills="Honor kills (HK)|nEnemy kills you received honor credit for, including shared kills.",
    rp="Rank points (RP)",
}
local function statHeading(c,x,y,width,key,title)
    c:compactStatTitle(x,y,width,key,title,nil,13,34)
    if statTips[key] then c:hit(x,y,width,34,nil,statTips[key]) end
end

-- Now omits the ID. Move the result and all data cells into that space,
-- keeping the map artwork and the bookmark action anchored to the row edges.
local idX,resultX=469,576
local matchColumns={
    {660,126,"killingBlows","Killing blows","KB",62},
    {790,122,"honorGained","Honor","honor",60},
    {920,92,"rp","RP","RP",52},
    {1020,86,"duration","Duration"},
    {1114,140,"ended","Played"},
}
function U.row(c,v,y,m,open)
    local h=m and 43 or 34
    local library=v.page=="history"
    local shift=library and 0 or resultX-idX
    if m then
        rule(c,236,y,1064)
        U.matchBackground(c,U.map(v,m),236,y,h)
        U.outcome(c,resultX-shift,y+9,m)
    else
        c:rect(236,y,1064,h,"nav")
        mid(c,resultX,y,73,h,"Result",13,"sub")
    end
    if m then c.fitHudText(c:label(249,y,208,h,m.map,16,"sky","LEFT",true),16)
    else fit(c,249,y,208,h,"Battleground",13,"sub") end
    if library then fit(c,idX,y,96,h,m and code(v,m) or "ID",13,m and "dim" or "sub","CENTER") end
    for _,col in ipairs(matchColumns) do
        local x,w,key,title,unit,numberWidth=unpack(col)
        x=x-shift
        if not m then
            if unit then statHeading(c,x,y,w,key,title)
            else mid(c,x,y,w,h,title,13,"sub") end
        elseif unit then
            local value=key=="honorGained" and v.honorText(m) or v.digits(m[key])
            local missing=value=="—"
            if library or missing then
                fit(c,x,y,w,h,value,15,missing and "dim" or c.statColors[key],"CENTER")
            else
                -- Keep units aligned down the column regardless of the number of digits.
                fit(c,x,y,numberWidth,h,value,16,c.statColors[key],"RIGHT")
                fit(c,x+numberWidth+5,y,w-numberWidth-5,h,unit,13,"sub")
            end
        elseif key=="duration" then
            local tint=m.duration and c.statColors.duration or "dim"
            fit(c,x,y,w,h,v.clock(m.duration),15,tint,"CENTER")
        else
            fit(c,x,y,w,h,v.stamp(m.ended),13,"dim","CENTER")
        end
    end
    if m then
        c:hit(236,y,1024,h,open,hint(v,m))
        save(c,v,1267,y+6,m)
    end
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
local function list(c,v,rows,a,b)
    U.row(c,v,150)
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
                fit(c,x,y,col[3],h,v.digits(value),size,value==nil and "dim" or c.statColors[key],"CENTER")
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
    U.heading(c,236,266,480,34,"Equipped at entry",18)
    local width=#items>10 and 357 or 738
    for i,item in ipairs(items) do
        local x=236+(i>10 and width+24 or 0)
        local y=316+(i-1)%10*U.itemRowHeight
        local click,tip=U.itemRow(c,x,y,width,width-48,item.key,nil,slotNames[item.slot],width-180)
        local level=v.itemLevel(item.key)
        right(c,x+width-132,y+23,128,18,"Item level  "..(level or "—"),13,level and "violet" or "dim")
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
    U.heading(c,408,94,460,40,m.map,26)
    fit(c,408,136,550,28,code(v,m).."    /    "..v.stamp(m.ended).."    /    "..c.statText("duration",v.clock(m.duration)).." elapsed",14,"sub")
    U.outcome(c,901,102,m)
    tabs(c,236,200,480,{"Scoreboard","Timeline","Equipment"},view.tab or 1,function(i) view.tab=i; v.refresh() end)
    icon(c,899,202,"Left",jump(-1),"Previous match")
    icon(c,943,202,"Right",jump(1),"Next match")
    rule(c,236,250,738)
    if view.tab==2 then
        local a,b,prev,more=v.slice("events",v.timeline,10)
        U.pager(c,791,268,#v.timeline,a,b,prev,more)
        U.heading(c,236,266,480,34,"Battle events",18)
        for i=a,b do
            local r,y=v.timeline[i],316+(i-a)*43
            rule(c,236,y,738)
            c:label(248,y,88,43,r.when,14,"accent")
            local label=fit(c,348,y,614,43,r.text,15,"sub")
            if label:IsTruncated() then c:hit(236,y,738,43,nil,r.text) end
        end
        if b<a then mid(c,236,431,738,50,"No events recorded",18,"dim") end
    elseif view.tab==3 then equipment(c,v)
    else roster(c,v) end
    frame(c,990,84,310,668,"faint")
    U.heading(c,1010,100,210,34,"Properties",18)
    save(c,v,1250,102,m)
    rule(c,1010,146,270)
    local result=m.result=="Win" and "wins" or m.result=="Loss" and "losses" or nil
    local fields={{"Result",m.result,result},{"Duration",v.clock(m.duration),"duration"},{"Queue",v.clock(m.wait),"queue"},
        {"Killing blows",m.killingBlows,"killingBlows"},{"Honor kills",m.honorableKills,"honorableKills"},
        {"Deaths",m.deaths,"deaths"},{"Damage",m.damageDone,"damageDone"},{"Healing",m.healingDone,"healingDone"},
        {"Honor",v.honorText(m),"honorGained"},{"Rank points",m.rp,"rp"},{"Reputation",m.repGained,"repGained"}}
    for i,p in ipairs(fields) do
        local y=154+(i-1)*38+(i>=4 and 12 or 0)+(i>=9 and 12 or 0)
        if i==4 or i==9 then rule(c,1010,y-6,270) end
        local key=p[3]
        local value=type(p[2])=="number" and v.digits(p[2]) or p[2] or "—"
        local tint=key and c.statColors[key] or "sub"
        if key and c.statIcons[key] then U.statLabel(c,1010,y,124,38,key,p[1])
        else c:label(1010,y,124,38,p[1],14,"sub") end
        fit(c,1142,y,138,38,value,16,value=="—" and "dim" or tint,"RIGHT")
    end
    fit(c,1010,601,270,27,"Hover for rewards and objectives",13,"dim")
    c:hit(1006,154,278,474,nil,v.matchTip)
    button(c,1010,652,270,"Map details",function() v.map(e) end)
    button(c,1010,698,270,"Back to previous view",v.back,true)
end
