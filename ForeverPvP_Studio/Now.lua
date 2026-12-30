local _,D=...
local U,pages=D.ui,D.pages
local right,mid,rule,frame,button=U.right,U.mid,U.rule,U.frame,U.button
local min,floor=math.min,math.floor

local function nextUp(c,v)
    frame(c,977,84,323,279)
    c:label(998,96,230,33,"Up next",21)
    U.icon(c,1254,97,"Right",function() v.records() end,"Review progress")
    local function step(y,image,t,detail,fn,tip)
        c:art("Tile",997,y+5,33,33,"paper",-2)
        c:icon(image,1006,y+14,15,"accent")
        c:label(1044,y,238,23,t,16)
        c:label(1044,y+24,238,20,detail,14,"dim")
        c:hit(990,y-4,294,57,fn,tip)
    end
    step(139,"Ranks",v.goal.progress,v.goal.estimate or v.goal.reward or "View rank rewards",function() v.records() end,v.rankTip)
    c:bar(1044,192,232,4,U.pct(v),"accent")
    rule(c,998,209,279)
    local current
    for _,q in ipairs(v.quests) do if q.current then current=q end end
    step(221,"Season",current and current.title or "Weekly quests",
        current and current.status.."    •    "..current.reward or v.questSummary,function() v.go("quests") end,v.questSummary)
    rule(c,998,281,279)
    step(295,"Bolt",v.queued and "Best honor/h incl. queues" or "Best honor per hour",v.bestHonor,function() v.map() end,
        v.periods[v.period].." • "..(v.queued and "Including queues" or "Play time only"))
end

local function banner(c,e,tag,title,headline,sub,primary,action,secondary,other)
    local ink=e and "white" or "text"
    U.landscape(c,e,236,84,723,279,13)
    c:label(268,112,416,24,tag,14,e and "sky" or "violet")
    c:label(266,139,494,55,title,40,ink)
    c:label(268,201,420,32,headline,19,ink)
    c:label(268,235,414,26,sub,16,e and "sky" or "sub")
    button(c,268,292,160,primary,action,true,nil,40)
    button(c,440,292,143,secondary,other,false,nil,40)
end
local function focusMap(c,v,e)
    local latest=e.summary.matches[1]
    banner(c,e,"BATTLEGROUND",e.name,e.games.." battles     •     "..e.rate.." win rate",
        v.digits(e.marks).." marks     •     "..(e.tier or "Standing unavailable"),
        "Map details",function() v.map(e) end,latest and "Latest match" or "Rewards",
        function() if latest then v.match(latest,e) else v.rewards("maps",e) end end)
    frame(c,977,84,323,279)
    c:label(998,95,238,37,"Map activity",21)
    U.icon(c,1256,98,"Close",function() v.view.pick=nil; v.refresh() end,"Return to Now")
    for i,k in ipairs({{"Honor / hour",v.digits(e.rates.hour)},{"RP / hour",v.digits(e.rates.rpHour)},{"Average queue",e.queue}}) do
        local y=147+(i-1)*47
        rule(c,998,y,280)
        c:label(998,y,155,47,k[1],16,"sub")
        right(c,1158,y,120,47,k[2],19)
    end
    button(c,998,303,280,"Open map library",function() v.history(e) end)
end

local modes={}
function modes.field(c,v)
    local session=v.session and v.session.n>0
    local s=session and v.session or v.s
    local m=s.matches[1]
    local first=v.matchCount==0
    banner(c,nil,session and "THIS SESSION" or v.periods[v.period]:upper(),first and "Ready for battle" or session and "Session recap" or "Field report",
        first and "Explore your battlegrounds" or s.w.." wins     /     "..s.l.." losses     •     "..s.rate.." win rate",
        first and "Your first completed match starts the library." or v.digits(s.k).." final blows     •     "..v.digits(s.hk).." honor kills",
        m and "Latest report" or "Compare maps",function() if m then v.match(m) else v.map() end end,
        "View progress",function() v.records() end)
    nextUp(c,v)
end
function modes.city(c,v)
    banner(c,nil,"CAPITAL CITY","Plan your loadout","Rank "..(v.rank or "—").."     •     "..v.digits(v.honor).." honor",
        v.favoriteCost,"Available gear",function() v.rewards("ranks",nil,true) end,"Wishlist",function() v.rewards("favorites") end)
    frame(c,977,84,323,279)
    c:label(997,95,268,36,"Ready to buy",21)
    c:label(998,132,279,25,"Unlocked rank rewards you can afford",15,"dim")
    local count=0
    for _,item in ipairs(v.items) do
        if not item.owned then
            local y=164+count*61
            rule(c,998,y,278)
            c:item(998,y+13,35,item.id)
            c:label(1045,y+5,196,25,item.name,16)
            c:label(1045,y+30,196,22,item.price,14,"dim")
            c:hit(1041,y,202,59,nil,item.tip)
            U.icon(c,1249,y+15,item.saved and "Check" or "Plus",item.favorite,"Toggle wishlist","accent")
            count=count+1
            if count==3 then break end
        end
    end
    if count==0 then
        mid(c,996,197,285,45,"No new rank purchases available.",16,"sub")
        button(c,997,283,282,"Browse honor gear",function() v.rewards("honor") end)
    end
end
function modes.queue(c,v)
    local ctx=v.context
    local q,e=ctx.queue,ctx.map
    local m=e and e.summary.matches[1]
    banner(c,e,q.ready and "INVITATION READY" or "IN QUEUE",ctx.title,
        q.ready and "Accept using the game prompt" or "Waited  "..v.clock(q.wait).."     •     Estimate  "..v.clock(q.estimate),
        e and e.rate.." won     •     "..e.queue.." average queue" or "Waiting for map information",
        m and "Review last battle" or "Compare maps",function() if m then v.match(m,e) else v.map() end end,
        "Edit HUD",function() v.edit(1) end)
    frame(c,977,84,323,279)
    c:label(998,96,272,32,"Active queues",21)
    c:label(998,130,279,25,"Waited   /   Estimated",14,"dim")
    for i,item in ipairs(ctx.queues) do
        if i>4 then break end
        local y=159+(i-1)*48
        rule(c,998,y,281)
        c:label(998,y,152,47,item.map,15)
        right(c,1152,y,126,47,item.ready and "Ready" or v.clock(item.wait).."   /   "..v.clock(item.estimate),15,item.ready and "mint" or "accent")
        c:hit(990,y,293,47,function() v.map(U.map(v,item)) end,"Map details")
    end
end
function modes.result(c,v)
    local ctx=v.context
    local m=ctx.battle
    banner(c,ctx.map,"BATTLE COMPLETE",m.result=="Win" and "Victory" or m.result=="Loss" and "Defeat" or m.result or "Battle report",
        m.map.."    •    "..v.clock(m.duration),v.honorText(m).." honor    •    "..v.digits(m.rp).." RP",
        "Open scoreboard",function() v.match(m,ctx.map) end,m.bookmarked and "Remove bookmark" or "Bookmark",function() v.toggleBookmark(m) end)
    nextUp(c,v)
end
local function teamSummary(c,ctx)
    local teams=ctx.composition
    frame(c,934,310,366,442)
    c:label(953,320,328,35,"Team composition",20)
    for i,side in ipairs(teams.sides) do
        local x=954+(i-1)*180
        c:label(x,368,108,27,side.label,17,side.tint)
        right(c,x+109,368,37,27,side.total>0 and side.total or "—",19)
        c:label(x,395,146,23,"Avg. rank   "..side.average,14,"dim")
    end
    for i,k in ipairs(teams.classes) do
        local y=427+(i-1)*35
        rule(c,954,y,326)
        mid(c,954,y,30,35,k.left,16,k.left==0 and "dim" or "blue")
        mid(c,1063,y,108,35,k.label,15)
        mid(c,1250,y,30,35,k.right,16,k.right==0 and "dim" or "red")
        -- Mirror the bars around the class name on one scale for both teams.
        local left=floor(68*(tonumber(k.left) or 0)/teams.peak)
        local rightWidth=floor(68*(tonumber(k.right) or 0)/teams.peak)
        if left>0 then c:rect(1057-left,y+15,left,5,"blue") end
        if rightWidth>0 then c:rect(1177,y+15,rightWidth,5,"red") end
    end
end

local function flag(c,n,x,score,opponent)
    local status,tint=n.status,n.color
    if n.state=="Carried" then status="Taken by "..opponent.label
    elseif n.state=="Dropped" and n.timer then status,tint="Dropped   "..status,"gold" end
    c:art("Disc",x+115,446,104,104,score.color,-3,.12)
    c:icon(n.icon,x+141,472,52,score.color)
    mid(c,x+18,571,298,38,n.name,21)
    mid(c,x+18,613,298,32,status,18,tint)
    if n.timer then c:bar(x+59,665,216,5,n.pct,tint) end
end

local function objective(c,n,x,y,w,h)
    local tint=n.color=="white" and "sub" or n.color
    local status=n.status
    if n.state==n.faction then status="Held"
    elseif n.state=="Contested" then
        tint="timerGold"
        if n.timer then status="Contested   "..status end
    elseif n.state=="Dropped" and n.timer then status="Dropped   "..status end
    local compact=h<50 and #status>11
    local split=w-(compact and 114 or #status>11 and 137 or 95)
    local size=(h<34 or compact) and 14 or 16
    c:icon(n.icon,x,y+floor((h-18)/2),18,tint)
    local label=c:label(x+28,y,split-32,h,n.name,size)
    c.fitHudText(label,size,n.short)
    c.fitHudText(right(c,x+split,y,w-split,h,status,size-1,tint),size-1)
    if n.timer then c:bar(x,y+h-4,w,3,n.pct,tint) end
end

local function objectives(c,ctx)
    local columns={Alliance={},Horde={}}
    local unassigned={}
    for _,n in ipairs(ctx.nodes) do
        -- An assault follows the attacker. A destroyed fort returns to its
        -- home column without changing its state or the battleground score.
        local list=columns[n.attacker or n.faction or n.homeFaction] or unassigned
        list[#list+1]=n
    end
    -- Show neutral and unknown objectives just once, after faction rows.
    for _,n in ipairs(unassigned) do
        local list=#columns.Alliance<=#columns.Horde and columns.Alliance or columns.Horde
        list[#list+1]=n
    end
    local rows=math.max(1,#columns.Alliance,#columns.Horde)
    local step=min(72,floor(350/rows))
    for i,score in ipairs(ctx.scores) do
        local x=236+(i-1)*348
        frame(c,x,310,334,442)
        c:label(x+19,319,184,47,score.label,21,score.color)
        right(c,x+205,319,110,47,score.value,27,score.color)
        c:bar(x+19,371,296,6,score.pct,score.color)
        local list=columns[score.label]
        if ctx.map and ctx.map.scene=="Pines" and list[1] then
            flag(c,list[1],x,score,ctx.scores[3-i])
        elseif #list==0 then
            mid(c,x+18,389,298,360,#ctx.nodes==0 and "Waiting for objectives" or "No objectives held",15,"dim")
        else
            for j,n in ipairs(list) do
                local y=388+(j-1)*step
                if j>1 then rule(c,x+19,y,296) end
                objective(c,n,x+19,y,296,step)
            end
        end
    end
end

local function live(c,v)
    local ctx=v.context
    local m=ctx.battle
    U.cover(c,ctx.map,236,84,1064,108,10)
    c:rect(236,84,1064,108,"dark",-4,.45)
    c:art("MapFade",236,84,800,108,"0B1230",-3,.94):SetTexCoord(1,0,0,1)
    c:label(262,100,161,26,"LIVE    /    "..v.clock(m.duration),15,"sky","LEFT",true)
    if ctx.estimate then c:label(432,100,648,26,ctx.estimate,16,"white","LEFT",true) end
    c:label(260,127,815,48,m.map,33,"white","LEFT",true)
    button(c,1118,118,158,"Back to battle",v.close,true,nil,40)
    frame(c,236,208,1064,86)
    local function stat(i,label,value,tint)
        local x=236+(i-1)*152
        if i>1 then c:rect(x,227,1,48,"line") end
        mid(c,x+5,219,142,24,label,15,"dim")
        mid(c,x+5,243,142,37,value,23,tint)
    end
    for i,s in ipairs(ctx.stats) do stat(i,s.label,s.value) end
    stat(6,"Honor",v.digits(ctx.honor),"gold")
    stat(7,"RP",v.digits(ctx.rp),"accent")
    objectives(c,ctx)
    teamSummary(c,ctx)
end

-- Now uses battle time like Original. Compare Maps can include queue time.
function U.mapStats(c,v,e,x,y,pace)
    if e.rep then
        local gain=e.summary.repGained
        c:label(x+14,y,115,22,e.tier,16)
        if gain then right(c,x+133,y,107,22,"+"..v.digits(gain).." rep",13,"mint") end
        c:bar(x+14,y+25,226,8,e.rep,"accent")
        c:label(x+14,y+36,158,20,e.amount or "Maximum standing",13,"dim")
        right(c,x+173,y+36,67,20,string.format("%.1f%%",e.rep*100),14,"sub")
    else
        mid(c,x,y,254,56,"Reputation unavailable",13,"dim")
    end
    rule(c,x+14,y+59,226)
    local function stat(dx,title,value,tint)
        local label=mid(c,x+dx,y+62,76,25,value,21,tint)
        c.fitHudText(label,21)
        mid(c,x+dx,y+87,76,17,title,13,"dim")
    end
    if e.games>0 then
        c:rect(x+88,y+68,1,32,"line")
        c:rect(x+166,y+68,1,32,"line")
        stat(11,"Games",v.digits(e.games))
        stat(89,"Wins",v.digits(e.wins))
        stat(167,"Win rate",e.rate,"mint")
    else
        mid(c,x,y+62,254,42,"No games played",14,"dim")
    end
    local top=y+107
    c:card(x+10,top,234,25,"nav",-3)
    if pace.hour or pace.rpHour then
        local function rate(dx,image,n,suffix,tint)
            c:icon(image,x+dx,top+6,13,tint)
            local label=c:label(x+dx+19,top,94,25,n and v.digits(n)..suffix or "—",13,tint)
            c.fitHudText(label,13)
        end
        rate(15,"Honor",pace.hour," honor/h","gold")
        rate(132,"Ranks",pace.rpHour," RP/h","mint")
    else
        mid(c,x+12,top,230,25,"No timed battles",13,"dim")
    end
end

function U.mapTip(v,e)
    return e.name.."|n"..(e.lifetime and "Lifetime record" or v.periods[v.period])..
        (e.detail and "|n"..e.detail or "")
end

function pages.home(c,v)
    local kind=v.context.kind
    if v.view.activity~=kind then v.view.pick,v.view.activity=nil,kind end
    if kind=="live" then return live(c,v) end
    local chosen=v.maps[v.view.pick]
    if chosen then focusMap(c,v,chosen) else modes[kind](c,v) end
    c:label(236,363,467,45,"Battlegrounds",21)
    right(c,999,363,276,45,"Compare maps",15,"accent")
    c:icon("Right",1286,380,12,"accent")
    c:hit(1110,365,190,43,function() v.map() end)
    for i,e in ipairs(v.maps) do
        local x,y=236+(i-1)*270,408
        local on=chosen==e
        frame(c,x,y,254,188,"card",on and "accent" or "track")
        U.cover(c,e,x+1,y+1,252,45)
        c:art("MapFade",x+1,y+1,242,45,"0C131F",-5):SetTexCoord(1,0,0,1)
        c:rect(x+1,y+1,252,45,"0C131F",-4,.24)
        U.corners(c,x,y,254,188,9)
        c:label(x+14,y+1,210,44,e.name,18,"white","LEFT",true)
        c:icon(on and "Check" or "Right",x+228,y+17,12,"white")
        if on then c:rect(x+1,y+43,252,3,"accent",-2) end
        U.mapStats(c,v,e,x,y+50,e.summary)
        c:hit(x,y,254,188,function(b)
            if b=="RightButton" then v.history(e)
            elseif on then v.map(e)
            else v.view.pick=i; v.refresh() end
        end,U.mapTip(v,e).."|nRates exclude queues.|nSelect to feature • Select again for details • Right-click for history")
    end
    local matches=chosen and chosen.summary.matches or v.s.matches
    c:label(236,598,735,32,chosen and chosen.name.."    /    Recent matches" or "Recent matches",21)
    right(c,1088,598,187,32,"Open library",15,"accent")
    c:icon("Right",1286,608,12,"accent")
    c:hit(1100,598,200,32,function() v.history(chosen) end)
    if #matches==0 then
        U.empty(c,236,659,1064,"No matches here yet","Complete a battle or choose a different period.")
    end
    for i=1,min(3,#matches) do
        local m=matches[i]
        U.row(c,v,630+(i-1)*43,m,function() v.match(m,chosen) end)
    end
end
