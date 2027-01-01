local _,P=...
local T=P.UI.tooltip
local D=P.studio
local U,pages=D.ui,D.pages
local right,mid,rule,frame,button=U.right,U.mid,U.rule,U.frame,U.button
local min,floor=math.min,math.floor
local statText=P.UI.statText

-- The banner and every activity panel share the same lower edge.
local bannerHeight=244
local function sideCard(c,title)
    frame(c,977,84,323,bannerHeight)
    c:label(998,96,250,33,title,18,"sky")
end

local function nextUp(c,v)
    sideCard(c,"Up next")
    U.icon(c,1254,97,"Right",function() v.records() end,"Review progress")
    local function step(y,image,tint,t,detail,fn,tip,titleTint)
        c:art("Tile",997,y+5,33,33,"raised",-2)
        c:icon(image,1006,y+14,15,tint)
        U.fit(c,1042,y,238,22,t,15,titleTint or "text")
        U.fit(c,1042,y+22,238,20,detail,14,"sub")
        c:hit(990,y-4,294,57,fn,tip~=t and tip~=detail and tip or nil)
    end
    local progress=U.pct(v)
    step(133,"Ranks",c.statColors.rp,v.goal.progress,v.goal.estimate or v.goal.reward or "View rank rewards",
        function() v.records() end,v.rankTip,progress and c.statColors.rp)
    c:bar(1042,181,238,4,progress,c.statColors.rp)
    rule(c,998,196,280)
    local current=v.currentQuest
    step(206,"Season","accent",current and current.title or "Weekly quests",
        current and current.status.."    •    "..statText("rp",current.reward) or v.questSummary,
        v.openQuests,v.questSummary..v.questLinkHint)
    rule(c,998,258,280)
    step(267,"Bolt",c.statColors.honorGained,v.queued and "Best honor/h incl. queues" or "Best honor per hour",
        v.bestHonor,function() v.map() end,v.periods[v.period].." • "..(v.queued and "Including queues" or "Play time only"))
end

local function banner(c,e,tag,title,headline,sub,primary,action,secondary,other,style)
    U.landscape(c,e,236,84,723,bannerHeight,12,nil,style.background)
    local function line(x,y,w,h,text,size,tint)
        c.fitHudText(c:label(x,y,w,h,text,size,tint,"LEFT",true),size)
    end
    line(264,106,440,21,tag,13,style.tag)
    line(262,130,495,46,title,32,style.title or "white")
    line(264,183,465,26,headline,17,"sky")
    line(264,212,465,23,sub,15,style.detail or "sub")
    button(c,264,266,180,primary,action,true,nil,38)
    button(c,456,266,166,secondary,other,false,nil,38)
end
local function focusMap(c,v,e)
    local latest=e.summary.matches[1]
    banner(c,e,"BATTLEGROUND",e.name,statText("games",e.games).." battles     •     "..statText("winRate",e.rate).." win rate",
        statText("marks",v.digits(e.marks)).." marks     •     "..(e.tier and statText("repGained",e.tier) or "Standing unavailable"),
        "Map details",function() v.map(e) end,latest and "Latest match" or "Rewards",
        function() if latest then v.match(latest,e) else v.rewards("maps",e) end end,{tag="blue"})
    sideCard(c,"Map activity")
    U.icon(c,1256,98,"Close",function() v.view.pick=nil; v.refresh() end,"Return to Now")
    for i,k in ipairs({{"Honor / hour",v.digits(e.rates.hour),"honorGained"},
        {"RP / hour",v.digits(e.rates.rpHour),"rp"},{"Average queue",e.queue,"queue"}}) do
        local y=138+(i-1)*42
        rule(c,998,y,280)
        local tint=k[2]=="—" and "dim" or c.statColors[k[3]]
        c:label(998,y,155,42,k[1],14,"sub")
        right(c,1158,y,120,42,k[2],18,tint)
    end
    button(c,998,277,280,"Open map library",function() v.history(e) end)
end

local modes={}
function modes.field(c,v)
    local ctx=v.context
    local s=ctx.recent
    local m=s.matches[1]
    local first=v.matchCount==0
    local tag=ctx.session and "THIS SESSION" or v.periods[v.period]:upper()
    if not ctx.session and m then tag=tag.."    /    LAST "..s.n..(s.n==1 and " MATCH" or " MATCHES") end
    local score=statText("wins",s.w)..(s.w==1 and " win" or " wins").."     /     "
        ..statText("losses",s.l)..(s.l==1 and " loss" or " losses")
    score=score..(s.winPct and "     •     "..statText("winRate",s.rate).." win rate" or "     •     No results yet")
    local combat=statText("killingBlows",v.digits(s.k)).." killing blows     •     "
        ..statText("honorableKills",v.digits(s.hk)).." honor kills"
    banner(c,nil,tag,first and "Ready for battle" or ctx.session and "Session recap" or "Field report",
        first and "Explore your battlegrounds" or m and score or "No matches in this period",
        first and "Your first completed match starts the library." or not m and "Choose another period to see recent results."
            or s.played>0 and combat or "No complete scoreboard recorded",
        m and "Latest report" or "Compare maps",function() if m then v.match(m) else v.map() end end,
        "View progress",function() v.records() end,{background="FieldReport",tag="violet",title=first and "mint"})
    if not m then return nextUp(c,v) end
    sideCard(c,ctx.session and "Session highlights" or "Recent highlights")
    for i,index in ipairs({5,1,2}) do
        local best=ctx.highlights[index]
        local match=best.match
        local y=136+(i-1)*61
        local tint=match and c.statColors[best.key] or "dim"
        rule(c,998,y,280)
        c:icon(c.statIcons[best.key],999,y+21,17,tint)
        U.fit(c,1028,y+6,150,24,"Most "..best.label:lower(),14,"sub")
        U.fit(c,1028,y+30,245,23,match and match.map or "No data",13,"dim")
        U.fit(c,1180,y+6,98,24,best.value,18,tint,"RIGHT")
        if match then c:hit(990,y,297,61,function() v.match(match) end,match.map.."|n"..v.stamp(match.ended)..T.action("Open report")) end
    end
end
function modes.city(c,v)
    banner(c,nil,"CAPITAL CITY","Plan your loadout",v.favoriteCost,v.favoriteNeed,
        "Available gear",function() v.rewards("ranks",nil,true) end,"Wishlist",function() v.rewards("favorites") end,
        {background="Loadout",tag="gold",detail=v.favoriteNeedColor})
    if v.favoriteTip then c:hit(264,183,465,52,nil,v.favoriteTip) end
    sideCard(c,"Ready to buy")
    c:label(998,129,279,23,"Unlocked rank rewards you can afford",14,"dim")
    local count=0
    for _,item in ipairs(v.items) do
        if not item.owned then
            local y=157+count*52
            rule(c,998,y,278)
            c:item(998,y+9,35,item.id)
            U.fit(c,1045,y+3,item.gain and 127 or 196,23,item.name,15)
            if item.gain then U.fit(c,1174,y+3,67,23,item.gain,13,"mint","RIGHT") end
            U.itemCost(c,1045,y+26,196,item,true)
            c:hit(1041,y,202,52,nil,item.tip)
            U.wishlistButton(c,1249,y+10,item,"accent")
            count=count+1
            if count==3 then break end
        end
    end
    if count==0 then
        mid(c,996,197,285,45,"No new rank purchases available.",16,"sub")
        button(c,997,266,282,"Browse honor gear",function() v.rewards("honor") end)
    end
end
function modes.queue(c,v)
    local ctx=v.context
    local q,e=ctx.queue,ctx.map
    local m=e and e.summary.matches[1]
    banner(c,e,q.ready and "INVITATION READY" or "IN QUEUE",ctx.title,
        q.ready and "Accept using the game prompt" or "Waited  "..statText("queue",v.clock(q.wait)).."     •     Estimate  "..statText("estimate",v.clock(q.estimate)),
        e and statText("winRate",e.rate).." won     •     "..statText("queue",e.queue).." average queue" or "Waiting for map information",
        m and "Review last battle" or "Compare maps",function() if m then v.match(m,e) else v.map() end end,
        "Edit HUD",function() v.edit(1) end,{tag=q.ready and "mint" or "blue"})
    sideCard(c,"Active queues")
    local function queueRow(y,h,item)
        local size=item and 15 or 13
        U.fit(c,998,y,144,h,item and item.map or "Battleground",item and 14 or 13,item and "sub" or "dim")
        if item and item.ready then
            local top=y+floor((h-24)/2)
            c:card(1211,top,68,24,"winFill")
            mid(c,1211,top,68,24,"Ready",14,"mint")
        else
            U.fit(c,1144,y,63,h,item and v.clock(item.wait) or "Waited",size,item and item.wait and c.statColors.queue or "dim","CENTER")
            U.fit(c,1211,y,68,h,item and v.clock(item.estimate) or "Estimate",size,item and item.estimate and c.statColors.estimate or "dim","CENTER")
        end
    end
    queueRow(132,24)
    local height=#ctx.queues>3 and 40 or 50
    for i,item in ipairs(ctx.queues) do
        if i>4 then break end
        local y=160+(i-1)*height
        rule(c,998,y,281)
        queueRow(y,height,item)
        c:hit(990,y,293,height,function() v.map(U.map(v,item)) end,"Map details")
    end
end
function modes.result(c,v)
    local ctx=v.context
    local m=ctx.battle
    banner(c,ctx.map,"BATTLE COMPLETE",m.result=="Win" and "Victory" or m.result=="Loss" and "Defeat" or m.result or "Battle report",
        m.map.."    •    "..statText("duration",v.clock(m.duration)),
        statText("honorGained",v.honorText(m)).." honor    •    "..statText("rp",v.digits(m.rp)).." RP",
        "Open scoreboard",function() v.match(m,ctx.map) end,m.bookmarked and "Remove bookmark" or "Bookmark",function() v.toggleBookmark(m) end,
        {tag="violet",title=m.result=="Win" and c.statColors.wins or m.result=="Loss" and c.statColors.losses})
    nextUp(c,v)
end
local liveBottom=752
local function teamSummary(c,ctx)
    local teams=ctx.composition
    frame(c,934,300,366,liveBottom-300)
    c:label(954,312,220,36,"Team composition",18,"sky")
    button(c,1194,314,86,"Roster",teams.open,false,"Show all players",31)
    U.teamHeader(c,teams,944,356,346,true)
    U.teamClasses(c,teams,950,427,334,35)
end

local function flag(c,n,x,score,opponent)
    local status,tint=n.status,n.color
    if n.state=="Carried" then status="Taken by "..opponent.label
    elseif n.state=="Dropped" and n.timer then status,tint="Dropped   "..status,"gold" end
    c:art("Disc",x+115,446,104,104,score.color,-3,.12)
    c:icon(n.icon,x+141,472,52,score.color)
    mid(c,x+18,571,298,38,n.name,19)
    mid(c,x+18,613,298,32,status,16,tint)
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
    local compact=h<35 and #status>11
    local split=w-(compact and 114 or #status>11 and 137 or 95)
    local size=(h<34 or compact) and 14 or 15
    c:icon(n.icon,x,y+floor((h-18)/2),18,tint)
    local label=c:label(x+28,y,split-32,h,n.name,size)
    c.fitHudText(label,size,n.short)
    c.fitHudText(right(c,x+split,y,w-split,h,status,size-1,tint),size-1)
    if n.timer then c:bar(x,y+h-4,w,3,n.pct,tint) end
end

local function battleEvents(c,events,top)
    frame(c,236,top,682,liveBottom-top)
    c:label(256,top+12,642,36,"Battle events",18,"sky")
    local first=top+54
    local available=liveBottom-15-first
    -- Reserve the same bottom inset as the class list. Keep sparse logs at
    -- normal density even while waiting for the first announcements.
    local capacity=min(6,floor(available/27))
    local function edge(i) return first+floor(i*available/capacity) end
    for i=1,math.min(capacity,#events) do
        local y,event=edge(i-1),events[i]
        local h=edge(i)-y
        rule(c,256,y,642)
        c:label(256,y,80,h,event.when,14,"accent")
        local label=c:label(336,y,562,h,event.text,14,"sub")
        if label:IsTruncated() then c:hit(256,y,642,h,nil,event.text) end
    end
    if #events==0 then
        rule(c,256,first,642)
        mid(c,256,first,642,available,"Waiting for a battleground announcement",14,"dim")
    end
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
    local scene=ctx.map and ctx.map.scene
    local resource=scene=="Basin" or scene=="Isles"
    -- Match the class list rhythm and compress further for crowded factions.
    local step=min(35,floor((resource and 204 or 368)/rows))
    local height=resource and 84+math.max(3,rows)*step or 452
    for i,score in ipairs(ctx.scores) do
        local x=236+(i-1)*349
        frame(c,x,300,333,height)
        c:label(x+20,312,182,36,score.label,19,score.color)
        right(c,x+205,312,108,36,score.value,20,score.color)
        c:bar(x+20,354,293,5,score.pct,score.color)
        local list=columns[score.label]
        if scene=="Pines" and list[1] then
            flag(c,list[1],x,score,ctx.scores[3-i])
        elseif #list==0 then
            mid(c,x+20,372,293,height-84,#ctx.nodes==0 and "Waiting for objectives" or "No objectives held",15,"dim")
        else
            for j,n in ipairs(list) do
                local y=372+(j-1)*step
                if j>1 then rule(c,x+20,y,293) end
                objective(c,n,x+20,y,293,step)
            end
        end
    end
    if resource then battleEvents(c,ctx.events,316+height) end
end

local function live(c,v)
    local ctx=v.context
    local m=ctx.battle
    U.cover(c,ctx.map,236,84,1064,108,10)
    c:rect(236,84,1064,108,"dark",-4,.32)
    c:art("MapFade",236,84,900,108,"0B1230",-3,.97):SetTexCoord(1,0,0,1)
    c.fitHudText(c:label(262,100,812,42,m.map,28,"white","LEFT",true),28)
    c:icon("Clock",264,153,15,c.statColors.duration)
    local detail=statText("duration",v.clock(m.duration)).." elapsed"
    if ctx.estimate then detail=detail.."     /     "..ctx.estimate end
    c.fitHudText(c:label(288,147,786,26,detail,15,"sky","LEFT",true),15)
    button(c,1110,121,162,"Back to battle",v.close,true)

    -- Match the value-first hierarchy on the Now battleground cards.
    frame(c,236,208,1064,76)
    local function edge(i) return 236+floor(i*1064/6) end
    local function stat(i,key,title,value,paint)
        local x=edge(i-1)
        local w=edge(i)-x
        if i>1 then c:rect(x,224,1,44,"line") end
        c:scoreLabel(x+8,221,w-16,26,value,19,c.statColors[key],paint)
        c:compactStatTitle(x,249,w,key,title,nil,13)
    end
    for i,s in ipairs(ctx.stats) do
        stat(i,s.key,i==1 and "Killing blows" or i==2 and "Honor kills" or s.label,s.value,s.paint)
    end
    stat(6,"honorGained","Honor",v.digits(ctx.honor))
    c:hit(236,208,edge(5)-236,76,nil,"Personal scoreboard|nA dash means WoW has not supplied a displayable value.")
    c:hit(edge(5),208,edge(6)-edge(5),76,nil,"Honor gained since entry|nThe final payout may arrive after the battle.")
    objectives(c,ctx)
    teamSummary(c,ctx)
end

-- Now uses battle time. Compare Maps can include queue time.
function U.mapStats(c,v,e,x,y,pace)
    if e.rep then
        local gain=e.summary.repGained
        U.fit(c,x+14,y,115,23,e.tier,15,"reputation")
        if gain then U.fit(c,x+133,y,107,23,"+"..v.digits(gain).." rep",13,"reputation","RIGHT") end
        c:reputationProgress(x+14,y+28,226,e.rep,e.amount)
    else
        mid(c,x,y,254,56,"Reputation unavailable",13,"dim")
    end
    rule(c,x+14,y+60,226)
    local function stat(dx,title,value,tint)
        local label=mid(c,x+dx,y+66,76,25,value,19,tint)
        c.fitHudText(label,19)
        mid(c,x+dx,y+91,76,19,title,13,"sub")
    end
    if e.games>0 then
        c:rect(x+88,y+70,1,36,"line")
        c:rect(x+166,y+70,1,36,"line")
        stat(11,"Games",v.digits(e.games),c.statColors.games)
        stat(89,"Wins",v.digits(e.wins),c.statColors.wins)
        stat(167,"Win rate",e.rate,e.rate=="—" and "dim" or c.statColors.winRate)
    else
        mid(c,x,y+66,254,44,"No games played",14,"dim")
    end
    local top=y+116
    c:card(x+10,top,234,27,"nav",-3)
    if pace.hour or pace.rpHour then
        local honor=pace.hour and v.digits(pace.hour).." honor/h" or "—"
        local rp=pace.rpHour and v.digits(pace.rpHour).." RP/h" or "—"
        local gold=pace.hour and c.statColors.honorGained or "dim"
        local mint=pace.rpHour and c.statColors.rp or "dim"
        c:icon("Honor",x+19,top+7,13,gold)
        U.fit(c,x+37,top,98,27,honor,13,gold)
        local label=U.fit(c,x+160,top,75,27,rp,13,mint,"RIGHT")
        -- Keep the trophy beside the fitted value as the digit count changes.
        c:icon("Ranks",x+235-min(75,math.ceil(label:GetStringWidth()))-18,top+7,13,mint)
    else
        mid(c,x+12,top,230,27,"No timed battles",13,"dim")
    end
end

function U.mapTip(v,e)
    return e.name.."|n"..T.field("Record",e.lifetime and "Lifetime" or v.periods[v.period],"violet")
        .."|n"..T.field("Battles",v.digits(e.games),"games").."|n"..T.field("Win rate",e.rate,"winRate")
        ..(e.detail and "|n"..e.detail or "")
end

function pages.home(c,v)
    local kind=v.context.kind
    if v.view.activity~=kind then v.view.pick,v.view.activity=nil,kind end
    if kind=="live" then return live(c,v) end
    local chosen=v.maps[v.view.pick]
    if chosen then focusMap(c,v,chosen) else modes[kind](c,v) end
    local function section(y,title,link,action)
        U.heading(c,236,y,735,48,title)
        right(c,1088,y,187,48,link,14,"accent")
        c:icon("Right",1286,y+18,12,"accent")
        c:hit(1100,y+6,200,36,action)
    end
    local heading=84+bannerHeight
    local y,height=heading+48,206
    section(heading,"Battlegrounds","Compare maps",function() v.map() end)
    for i,e in ipairs(v.maps) do
        local x=236+(i-1)*270
        local on=chosen==e
        U.mapCard(c,e,x,y,254,height,45,on and "selected")
        c.fitHudText(c:label(x+14,y+1,210,44,e.name,17,on and "violet" or "sky","LEFT",true),17)
        c:icon(on and "Check" or "Right",x+228,y+17,12,on and "accent" or "sky")
        if on then c:rect(x+1,y+43,252,3,"accent",-2) end
        U.mapStats(c,v,e,x,y+54,e.summary)
        c:hit(x,y,254,height,function(b)
            if b=="RightButton" then v.history(e)
            elseif on then v.map(e)
            else v.view.pick=i; v.refresh() end
        end,U.mapTip(v,e).."|nRates exclude queues.|n|n"
            ..T.field("Left-click",on and "Map details" or "Feature map","violet")
            .."|n"..T.field("Right-click","Match history","violet"))
    end
    local matches=chosen and chosen.summary.matches or v.s.matches
    local recent=y+height
    section(recent,chosen and chosen.name.."    /    Recent matches" or "Recent matches",
        "Open library",function() v.history(chosen) end)
    if #matches==0 then
        U.empty(c,236,659,1064,"No matches here yet","Complete a battle or choose a different period.")
    end
    for i=1,min(3,#matches) do
        local m=matches[i]
        U.row(c,v,recent+48+(i-1)*43,m,function() v.match(m,chosen) end)
    end
end
