local addon,P=...
local fmt,read=string.format,P.read
local L=P.layout
local I=P.interface
local T=P.UI.tooltip
local function val(x) return tostring(x or "—") end
local function clock(s)
    if not s then return "—" end
    s=math.max(0,math.floor(s))
    return fmt("%02d:%02d",math.floor(s/60),s%60)
end
local function label(f,x,y,w,font)
    local s=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    s:SetPoint("TOPLEFT",x,y); s:SetWidth(w); s:SetJustifyH("LEFT")
    s:SetWordWrap(false)
    return s
end
local function fixedPanel(name,w,h)
    local f=CreateFrame("Frame",name,UIParent)
    f:SetSize(w,h); f:EnableMouse(true); f:SetClampedToScreen(true)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetColorTexture(P.UI.rgb("bg"))
    bg:SetAllPoints()
    return f
end
local function panel(name,w,h)
    local f=fixedPanel(name,w,h)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    return f
end
local function button(f,x,y,w,title,fn)
    local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    b:SetSize(w,23); b:SetPoint("TOPLEFT",x,y); b:SetText(title); b:SetScript("OnClick",fn)
    return b
end
local A=P.analytics
local statColors=P.UI.statColors
local function advice(map)
    local l=map:lower()
    if l:find("warsong") then return "Bring their flag home while yours is safe","Flags" end
    if l:find("arathi") then return "Hold bases to earn resources over time","Bases" end
    if l:find("alterac") then return "Defend towers and capture graveyards","Towers / graveyards" end
    return "Follow your team and watch the map","Objectives"
end
local UI=P.UI
local style=UI.hud
local O=P.objectives
local scenic=O.scene
local function digits(n)
    if n==nil then return "—" end
    return (tostring(n):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function fraction(a,b)
    if a and b and b>0 then return a/b end
end
local combatFields={
    {"KB","killingBlows","gold"},{"HK","honorableKills","mint"},{"Deaths","deaths","red"},
    {"Damage","damageDone","blue"},{"Healing","healingDone","mint"},
}
local summaryFills={wins="winFill",losses="lossFill",unknown="raised",duration="raised"}
local function resultField(c,x,y,width,key,caption,value)
    local fill=summaryFills[key]
    local h=fill and style.header or style.row
    local narrow=not fill and c.panelWidth<=350
    local pad=narrow and 5 or 8
    local tint=statColors[key] or "sub"
    c:card(x,y,width,h,fill or "card")
    c:icon(UI.statIcons[key] or "Scoreboard",x+pad,y+(h-style.smallIcon)/2,style.smallIcon,tint)
    local left=x+pad+style.smallIcon+style.gap
    local room=x+width-pad-left-style.gap
    -- Share the row according to the caption's actual width, keeping a gap before the value.
    local limit=math.floor(room*(width<130 and .66 or .54))
    local label=c:hudLabel(left,y,limit,h,caption,narrow and style.detail or style.body,"sub","LEFT",key=="duration" and "Time")
    local used=math.min(limit,math.ceil(label:GetStringWidth())+1)
    label:SetWidth(used)
    c:hudLabel(left+used+style.gap,y,room-used,h,value,style.value,value=="—" and "dim" or tint,"RIGHT")
end
local function matchStats(c,y,m,value,small)
    local width,gap=c.panelWidth-2*style.inset,style.gap
    local half=(width-gap)/2
    local outcome=m.result=="Win" and "wins" or m.result=="Loss" and "losses" or "unknown"
    resultField(c,style.inset,y,half,outcome,"Result",m.result)
    resultField(c,style.inset+half+gap,y,half,"duration","Duration",clock(m.duration))
    y=y+style.header
    if small then return y end

    y=y+gap
    local third=(width-2*gap)/3
    for i,field in ipairs(combatFields) do
        if i==4 then y=y+style.step end
        local w=i<=3 and third or half
        local x=style.inset+(i<=3 and i-1 or i-4)*(w+gap)
        local title,key=field[1],field[2]
        resultField(c,x,y,w,key,title,digits(value(m[key],key)))
        if key=="killingBlows" then c:hit(x,y,w,style.row,nil,"Killing blows")
        elseif key=="honorableKills" then c:hit(x,y,w,style.row,nil,"Honor kills include shared credit.") end
    end
    return y+style.row
end
local bannerHeight,stripHeight=74,style.strip
local idleHeight,sessionHeight=84,style.row
local function strip(c,y,divider,color,height)
    height=height or stripHeight
    c:art("Strip",0,y,c.panelWidth,height,color,-4,color=="bg" and .87 or 1)
    c:art("Tile",divider,y+(height-14)/2,1,14,"track",-2)
end
local function hourly(gain,elapsed)
    if gain and elapsed and elapsed>0 then return math.floor(gain*3600/elapsed+.5) end
end
local function gainStrip(c,y,honor,rp,elapsed,battle,timer,tint,result)
    local height=battle and stripHeight or sessionHeight
    local iconY=y+(height-style.smallIcon)/2
    local hint=battle and "Hourly rate uses your time in this battle."
        or not P.start and "Your session starts when you enter a battleground."
        or "Hourly rate includes queues and idle time."
    local divider=c.panelWidth/2
    local function metric(x,right,icon,title,gain,tint)
        local width=right-x
        local rate=hourly(gain,elapsed)
        c:icon(icon,x,iconY,style.smallIcon,tint)
        local inset=style.titleX-style.inset
        local rateWidth=math.min(79,math.floor((width-inset)*.54))
        local prefix=result and icon=="Honor" and not result.honorGained and "~+" or "+"
        c:hudLabel(x+inset,y,width-inset-rateWidth-style.gap,height,gain and prefix..digits(gain) or "—",style.value,gain and tint or "dim")
        local rateLabel=c:label(right-rateWidth,y,rateWidth,height,rate and digits(rate).."/h" or "—",style.detail,rate and "sub" or "dim","RIGHT")
        if rate and rate>=1000 and rateLabel:IsTruncated() then
            rateLabel:SetText(fmt("%.1fk/h",rate/1000))
        end
        local tip=icon=="Honor" and result and A.honorTip(result) or title
        if gain and not (result and icon=="Honor" and result.honorGained) then
            tip=tip.."|n"..T.field(battle and "This battle" or "This session",digits(gain),tint)
        end
        if rate then tip=tip.."|n"..T.field("Per hour",digits(rate),tint) end
        c:hit(x,y,width,height,nil,tip.."|n"..hint)
    end
    strip(c,y,divider,battle and "card" or "bg",height)
    if timer then
        c:icon("Clock",style.inset,iconY,style.smallIcon,tint)
        c:hudLabel(style.titleX,y,divider-40,stripHeight,timer,timer:find("^AFK") and style.detail or style.value,tint)
        if tint=="red" and timer:find("^PvP!") then
            c:hit(12,y,divider-18,stripHeight,nil,"Inactive debuff|n"..T.color("Enter PvP combat before it expires.","red"))
        elseif timer:find("^AFK") then
            c:hit(12,y,divider-18,stripHeight,nil,"Auto-AFK estimate|nBased on observed activity. The server may remove you earlier.")
        end
        metric(divider+style.inset,c.panelWidth-style.inset,"Honor","Honor",honor,statColors.honorGained)
    else
        metric(style.inset,divider-style.inset,"Honor","Honor",honor,statColors.honorGained)
        metric(divider+style.inset,c.panelWidth-style.inset,"Ranks","Rank points",rp,statColors.rp)
    end
end
-- Indexed by the character's home faction (0 Horde, 1 Alliance).
local reputationIDs=P.reputationIDs
local repFill="674b99"
local function progressBar(c,x,y,width,progress,amount,fill,height,barHeight)
    height=height or 16
    barHeight=barHeight or height
    c:bar(x,y+(height-barHeight)/2,width,barHeight,progress,fill,.78)
    c:label(x+8,y,width-76,height,amount,style.detail,"white","LEFT",true)
    c:label(x+width-68,y,60,height,fmt("%.1f%%",progress*100),style.detail,"white","RIGHT",true)
end
function UI:reputationProgress(x,y,width,progress,amount)
    progressBar(self,x,y,width,progress,amount or "Maximum standing",repFill,18)
end
local function reputation(scene)
    local name,tier,low,high,current=P.reputationInfo(scene)
    if not name or not tier then return end
    local standing=_G["FACTION_STANDING_LABEL"..tier] or "Standing "..tier
    local label=standing
    local progress,amount=1,nil
    if tier<8 then
        if not low or not high or not current or high<=low then return end
        local total=high-low
        local points=math.min(total,math.max(0,current-low))
        progress=points/total
        amount=digits(points).." / "..digits(total)
        local nextTier=_G["FACTION_STANDING_LABEL"..(tier+1)] or "next standing"
        standing=standing.."   "..amount.." reputation|n"..digits(total-points).." to "..nextTier
    end
    return name,label,progress,standing,amount
end
local function reputationBar(c,m,y,elapsed,cfg)
    local scene=scenic(m.map)
    if cfg.reputationMaps[scene]==false then return y end
    local name,label,progress,standing,amount=reputation(scene)
    if name and not amount then
        -- At Exalted there is no next tier or gain rate.
        if cfg.hideExalted then return y end
        c:art("Strip",0,y,c.panelWidth,stripHeight,"card",-4)
        progressBar(c,12,y,c.panelWidth-24,progress,label,repFill,stripHeight,12)
        c:hit(12,y,c.panelWidth-24,stripHeight,nil,name.."|n"..standing)
        c:art("Tile",0,y+stripHeight,c.panelWidth,1,"track",-2)
        return y+stripHeight+1
    end
    if c.readOnly then name,progress,standing,amount="Sample",.35,"Reputation","4,200 / 12,000" end
    if not name then return y end
    local divider=c.panelWidth-118
    strip(c,y,divider,"card")
    progressBar(c,12,y,divider-24,progress,amount,repFill,stripHeight,12)
    c:hit(12,y,divider-24,stripHeight,nil,name.."|n"..standing)
    local gain=c.readOnly and 275 or m.repGained
    local rate=hourly(gain,elapsed)
    local tip="Reputation gained in this battle"
    if rate then tip=tip.."|n"..T.color(digits(rate).." rep per hour","repGained") end
    c:icon("Ranks",divider+10,y+3,style.smallIcon,statColors.repGained)
    c:hudLabel(divider+30,y,c.panelWidth-divider-34,stripHeight,gain and "+"..digits(gain).." rep" or "—",style.value,gain and statColors.repGained or "dim")
    c:hit(divider+1,y,c.panelWidth-divider-1,stripHeight,nil,tip)
    c:art("Tile",0,y+stripHeight,c.panelWidth,1,"track",-2)
    return y+stripHeight+1
end
local markIDs={Frost=20560,Basin=20559,Pines=20558,Isles=274895}
local function markCount(id)
    return read((C_Item and C_Item.GetItemCount) or GetItemCount,id,false,false,false,false)
end
local markOrder={"Frost","Basin","Pines","Isles"}
local function weekly(r)
    if type(r.cap)=="number" and r.cap>0 and type(r.week)=="number" then
        return digits(r.week).." / "..digits(r.cap),math.max(0,r.cap-r.week)
    end
end
local function rankProgress(c,x,y,width,r)
    local capped=r.rank and r.rank>=14
    local pct=capped and 1 or fraction(r.step,r.threshold)
    if not pct then
        c:bar(x,y,width,16,nil,"mint",.78)
        c:label(x+8,y,width-16,16,"Unavailable",style.detail,"sub")
        return "Rank progress unavailable"
    end
    local amount=capped and "Maximum" or digits(r.step).." / "..digits(r.threshold)
    progressBar(c,x,y,width,math.max(0,math.min(1,pct)),amount,"187363")
    if capped then return "Highest rank reached" end
    local remaining=math.max(0,r.threshold-r.step)
    return digits(remaining).." rank points remaining",remaining
end
local function rankHeader(c,d,right)
    c:hudLabel(style.titleX,0,78,style.header,"Rank "..val(P.rank),style.title,"text","LEFT",nil,true)
    local first=108
    local tip=rankProgress(c,first,7,right-first,P)
    local amount,left=weekly(P)
    if amount then tip=tip.."|n"..T.field("Weekly RP",amount,"rp").."|n"..digits(left).." remaining" end
    c:hit(10,3,right-10,24,nil,tip)
    c:art("Strip",0,30,c.panelWidth,28,"card",-5,.48)
    c:icon("Honor",style.inset,36,style.icon,statColors.honorGained)
    c:hudLabel(style.titleX,33,62,22,digits(d.honor),style.value,statColors.honorGained,"LEFT",nil,true)
    c:hit(12,33,84,22,nil,"Current honor")
    c:art("Strip",first-12,36,1,16,"track")
    local step=(c.panelWidth-first-12)/#markOrder
    for i,scene in ipairs(markOrder) do
        local x=first+(i-1)*step
        local id=markIDs[scene]
        c:item(x,34,20,id,nil,false,true)
        c:hudLabel(x+25,33,step-25,22,digits(markCount(id)),style.value,"text","LEFT",nil,true)
    end
end
local classes,classNames,classColors,classIndex=UI.classes,UI.classNames,UI.classColors,UI.classIndex

-- Composition uses the transient scoreboard snapshot, never the saved match history.
local function composition()
    local frame,match,seen,folded,filter,compact
    local teams,lines,offset,teamWidth,teamHeight
    local factions={"Alliance","Horde"}
    local tints={"blue","red"}
    local unknown=#classes+1
    local function byRank(a,b)
        if a.rank~=b.rank then return (a.rank or -1)>(b.rank or -1) end
        return a.name<b.name
    end
    local grouping
    local function appendGroup(column,players,key,title,color)
        if key then
            column[#column+1]={heading=key,title=title,count=#players,color=color}
            if folded[key] then return end
        end
        for _,player in ipairs(players) do column[#column+1]=player end
    end
    local function rebuild()
        lines={{},{}}
        for s,t in ipairs(teams) do
            local column=lines[s]
            -- Filter the same class buckets in every view. Only the roster
            -- order changes, never the counts or the team rank averages.
            local ranks=grouping=="Rank" and {}
            for j,players in ipairs(t) do
                if #players>0 and (not filter or filter==j) then
                    if ranks then
                        for _,player in ipairs(players) do
                            local rank=player.rank or 0
                            ranks[rank]=ranks[rank] or {}
                            table.insert(ranks[rank],player)
                        end
                    elseif grouping=="Class" then
                        appendGroup(column,players,"class"..j,classNames[j] or "Unknown class",classColors[j])
                    else appendGroup(column,players) end
                end
            end
            if ranks then
                for rank=14,0,-1 do
                    local players=ranks[rank]
                    if players then
                        table.sort(players,byRank)
                        local title=rank>0 and "Rank "..rank or "Unknown rank"
                        appendGroup(column,players,"rank"..rank,title,tints[s])
                    end
                end
            end
        end
    end
    local function grouped(rows)
        local teams={peak=1}
        for s=1,2 do
            local t={total=0,rankCount=0,rankSum=0}
            for j=1,unknown do t[j]={} end
            teams[s]=t
        end
        for _,p in ipairs(rows) do
            local t=teams[2-p.side]
            local j=classIndex[p.class] or unknown
            t.total=t.total+1
            t[j][#t[j]+1]=p
            if p.rank then
                t.rankCount=t.rankCount+1
                t.rankSum=t.rankSum+p.rank
            end
            if j~=unknown then teams.peak=math.max(teams.peak,#t[j]) end
        end
        return teams
    end
    local function group(rows)
        teams=grouped(rows)
        for _,t in ipairs(teams) do
            for _,players in ipairs(t) do table.sort(players,byRank) end
        end
        rebuild()
    end
    local draw
    local function resize()
        compact=P.cfg.teamOverview==true
        local D=P.studio
        local w,h=compact and D.compactWidth or D.teamWidth,compact and D.compactHeight or D.teamHeight
        teamWidth,teamHeight=w,h
        frame:SetSize(w,h)
        frame:SetScale(math.min(1,(UIParent:GetWidth()-20)/w,(UIParent:GetHeight()-20)/h))
    end
    local function resetPages()
        offset={0,0}
        rebuild()
        draw()
    end
    local function setFilter(j)
        filter=j
        P.cfg.teamClassFilter=classes[j]
        if j and grouping=="Class" then folded["class"..j]=nil end
    end
    local function selectClass(j)
        if compact then P.cfg.teamOverview=false; resize() end
        setFilter(j)
        resetPages()
    end
    local function foldAll(value)
        if grouping=="Rank" then
            for rank=0,14 do folded["rank"..rank]=value end
        else
            for j=1,unknown do folded["class"..j]=value end
        end
        resetPages()
    end
    -- Build the same summary for Now and the roster, independently of
    -- the roster window's class filter, folded groups and scroll position.
    local function summary(groups)
        local v={classes={},sides={},peak=groups.peak}
        for j,label in ipairs(classNames) do
            local function count(t)
                if #t[j]>0 or (t.total>0 and #t[unknown]==0) then return #t[j] end
                return "—"
            end
            v.classes[j]={label=label,color=classColors[j],left=count(groups[1]),right=count(groups[2])}
        end
        for s,t in ipairs(groups) do
            v.sides[s]={label=factions[s],tint=tints[s],total=t.total,rankCount=t.rankCount,
                average=t.rankCount>0 and fmt("%.1f",t.rankSum/t.rankCount) or "—"}
        end
        return v
    end
    function I.teamCounts(rows)
        return summary(grouped(rows))
    end
    function I.teamSummary(m)
        local v=I.teamCounts(P.teamMatch==m and P.teamRows or {})
        v.open=function() I.openRoster(m) end
        for j,k in ipairs(v.classes) do
            k.choose=function() I.openRoster(m,j) end
        end
        return v
    end
    -- Keep independent page positions when the live scoreboard updates.
    local function teamView(c)
        local v=summary(teams)
        v.map,v.scene,v.compact=match.map,scenic(match.map),compact
        v.w,v.h,v.foldAll=teamWidth,teamHeight,foldAll
        v.grouping=grouping
        v.nextGrouping=function(button)
            local modes={"None","Class","Rank"}
            local index=grouping=="Class" and 2 or grouping=="Rank" and 3 or 1
            grouping=modes[1+(index-1+(button=="RightButton" and -1 or 1))%#modes]
            P.cfg.teamGrouping=grouping
            resetPages()
        end
        if filter then v.clear=function() selectClass(nil) end end
        v.close=function() frame:Hide() end
        v.toggle=function()
            P.cfg.teamOverview=not compact
            resize()
            draw()
        end
        for j,k in ipairs(v.classes) do
            k.selected=j==filter
            k.choose=function()
                if filter==j and not compact then selectClass(nil) else selectClass(j) end
            end
        end
        for s,side in ipairs(v.sides) do
            side.rows={}
            if not compact then
                for _,p in ipairs(lines[s]) do
                    local r={heading=p.heading~=nil}
                    if p.heading then
                        local key=p.heading
                        r.color=p.color or "sub"
                        r.folded=folded[key]
                        r.name=p.title.." ("..p.count..")"
                        r.tip=(r.folded and "Expand " or "Collapse ")..p.title
                        r.toggle=function() folded[key]=not folded[key]; rebuild(); draw() end
                    else
                        local j=classIndex[p.class] or unknown
                        local title=classNames[j] or "Unknown class"
                        r.color=classColors[j] or "sub"
                        r.name,r.rank,r.own=p.name,p.rank,p.own
                        r.tip=p.name.."|n"..title.." • "..(p.rank and "Rank "..p.rank or "Rank unavailable")
                    end
                    side.rows[#side.rows+1]=r
                end
            end
        end
        v.slice=function(s,capacity)
            local n=#lines[s]
            local start=math.floor(offset[s]/capacity)*capacity
            if start>=n then start=0 end
            offset[s]=start
            local function turn(step)
                return function() offset[s]=start+step; draw() end
            end
            return start+1,math.min(start+capacity,n),start>0 and turn(-capacity) or nil,
                start+capacity<n and turn(capacity) or nil
        end
        P.studio.teams(c,v)
    end
    draw=function()
        local c=frame.ui
        c:begin()
        teamView(c)
        c:finish()
    end
    local function refresh()
        if not frame or not frame:IsShown() then return end
        if match~=P.d.live or match.result then frame:Hide(); return end
        local rows=P.teamMatch==match and P.teamRows or nil
        if seen==rows and lines then return end
        seen=rows
        group(rows or {})
        draw()
    end
    local function open(fromDashboard,j)
        if not P.d.live then return end
        if not frame then
            frame=panel("ForeverPvPTeams",P.studio.teamWidth,P.studio.teamHeight)
            P.teams=frame
            frame.ui=UI.canvas(frame,true)
            frame:SetPoint("CENTER")
            -- Keep the whole roster above the dashboard, including its clickable rows.
            frame:SetFrameStrata("FULLSCREEN")
            table.insert(UISpecialFrames,"ForeverPvPTeams")
            frame:SetScript("OnHide",function() match,seen,teams,lines=nil,nil,nil,nil end)
        end
        match,offset,lines=P.d.live,{0,0},nil
        P.cfg.teamFolded=P.cfg.teamFolded or {}
        folded=P.cfg.teamFolded
        grouping=P.cfg.teamGrouping or (P.cfg.teamHeadings and "Class" or "None")
        if fromDashboard then
            P.cfg.teamOverview=false
            setFilter(j)
        else filter=classIndex[P.cfg.teamClassFilter] end
        resize()
        frame:Show()
        frame:Raise()
        refresh()
    end
    -- Dashboard links always open the requested roster, even when the window is visible.
    function I.openRoster(m,j)
        if m and m==P.d.live and not m.result then open(true,j) end
    end
    local function toggleTeams()
        if frame and frame:IsShown() then frame:Hide() else open() end
    end
    return toggleTeams,refresh
end
local openTeams,refreshTeams=composition()
local function dismissSummary()
    P.summary=nil
    if not P.d.live then P.view=3 end
    P.render()
end
local factionSky={[1]="AllianceSky",[0]="HordeSky"}
local function drawCalls(ui,m)
    local height=O.drawAnnouncements(ui,m)
    if height==0 and (m.layout or P.cfg.showAnnouncements~=false and not P.cfg.alertHideEmpty) then
        height=O.announcementHeaderHeight
        ui:card(0,0,ui.panelWidth,height)
        O.announcementHeader(ui,0)
    end
    return height
end
local alertSample={map="Arathi Basin",team=1}
local function detachedAnnouncements()
    local f=P.announcementPanel
    local m=P.d.live
    local testing=not m and O.hasReports(alertSample)
    local outside=not m and (testing or L.area()~="pvp")
    if P.uiHidden or (not testing and not L.visible(2)) or (not m and not outside) or (m and m.result) then
        f:Hide()
        return
    end
    local ui=f.ui
    ui:begin()
    local height=drawCalls(ui,m or alertSample)
    ui:finish()
    if height>0 then f:SetHeight(height); f:Show() else f:Hide() end
end

local function battleGains(m,d)
    local honor,rp=A.honor(m),m.rp
    if m==d.live then honor,rp=P.matchHonor(m),P.matchRP(m) or rp end
    local age=time()-math.max(m.scoreEvent or 0,m.scoreChanged or 0,m.at or time())
    local stale=m==d.live and age>=20
    local function value(v,key)
        if key=="deaths" and (m.observedDeaths or 0)>0 then
            return math.max(v or 0,m.observedDeaths)
        end
        if v==0 and (stale or (m.hiddenScores and m.hiddenScores[key])) then return nil end
        return v
    end
    if m~=d.live and m.honorGained==nil then honor=value(honor,"honorGained") end
    local elapsed=m.at and time()-m.at or m.duration
    if m.ended then elapsed=A.playTime(m) end
    return honor,rp,elapsed,value
end
function I.battleStats(m)
    local honor,rp,elapsed,value=battleGains(m,P.d)
    local stats={}
    for i,field in ipairs(combatFields) do
        local key=field[2]
        local stat={key=key,label=field[1],value=digits(value(m[key],key)),color=field[3]}
        if m==P.d.live and m.hiddenScores and m.hiddenScores[key] then
            stat.paint=function(label) return P.paintLiveScore(m,key,label) end
        end
        stats[i]=stat
    end
    return stats,honor,rp,elapsed
end
local hud,toggle
function P.drawHUD(c,m,mode,cfg)
    local d=P.d or {}
    local duel=not c.readOnly and (P.duel or P.encounter)
    local title=m and m.map or duel and (P.duel and "Duel" or "World PvP") or "PvP Arsenal"
    local live=m and not m.result
    local bars=live and m.bars
    local view=(not m or mode==1) and 1 or (live and 2 or 3)
    local small=view==1
    local scoreOnly=live and mode==4
    local timer,tint
    -- Results use a single title row above the reward strips.
    local valley=live and scenic(title)=="Frost"
    local headerHeight=m and (live and bannerHeight or 54) or idleHeight
    local idle=not (m or duel)
    if live then
        local remaining=m.previewSeconds or m==d.live and m.startsAt and math.ceil(m.startsAt-time())
        local countdown=remaining and remaining>0
        local waiting=m.waiting and not m.startsAt
        tint=countdown and (remaining<=10 and "red" or "gold") or waiting and "gold" or "mint"
        timer=countdown and (m.estimatedStart and "Est. " or "")..clock(remaining) or waiting and "Waiting" or clock(m.duration)
        if m.warning then
            timer,tint=m.warning,"red"
        elseif live and m==d.live and not countdown and not waiting then
            if P.inactiveRemaining then
                timer,tint="PvP! "..clock(P.inactiveRemaining),"red"
            elseif P.afkRemaining then
                timer="AFK est. "..clock(P.afkRemaining)
                tint=P.afkRemaining<=60 and "red" or "gold"
            end
        end
    end
    local function switch()
        if live then
            P.view=L.nextView(P.view)
            L.rememberView(m.map,P.view)
        else
            P.view=small and 3 or 1
        end
        hud()
    end
    if m then
        P.studio.hudBackdrop(c,scenic(title),headerHeight)
    else
        local sky=factionSky[d.team]
        local art=c:art(sky or "Watch",0,0,c.panelWidth,headerHeight,"white",-7)
        if sky then art:SetTexCoord(0,1,.10,.96) end
        c:art("Strip",0,0,c.panelWidth,headerHeight,"bg",-6,sky and .64 or .44)
    end
    c:icon(UI.panelIcons[1],style.inset,(style.header-style.icon)/2,style.icon,"mint")
    local actionX=c.panelWidth-33
    local viewX=actionX-29
    local titleEnd=(m and viewX or actionX)-style.inset
    if idle then rankHeader(c,d,titleEnd)
    else
        c:hudLabel(style.titleX,0,titleEnd-style.titleX,style.header,title,style.title,"text","LEFT",nil,true)
    end
    if not m then
        if not idle then c:label(style.inset,style.header,210,style.strip,"Rank "..val(P.rank).."     "..UI.statText("honorGained",digits(d.honor)).." honor",style.body,"mint") end
        gainStrip(c,headerHeight-sessionHeight,P.earned,P.earnedRP,P.start and time()-P.start,false)
    end
    local function tool(x,icon,fn,tip,target)
        local top,size=(style.header-22)/2,22
        c:card(x,top,size,size,"dark")
        c:icon(icon,x+4,top+4,14,"text")
        if c.practice and target then c:practice(target,x,top,size,size) end
        c:hit(x,top,size,size,fn,tip)
    end
    local tip=live and ("Show "..L.views[L.nextView(mode)]) or "Expand or collapse"
    if m then tool(viewX,(small or scoreOnly) and "Plus" or "Minus",switch,tip,"view") end
    if live then tool(actionX,"Battle",openTeams,"Team composition","teams")
    else tool(actionX,"Overview",toggle,"Open dashboard") end
    local y=headerHeight+6
    local function row(a,b,color,icon)
        local x,split=style.inset,math.floor(c.panelWidth/2)+18
        if icon then c:icon(icon,x,y+(style.row-style.icon)/2,style.icon,color); x=style.titleX end
        local label=c:hudLabel(x,y,(b and split-style.gap or c.panelWidth-style.inset)-x,style.row,a,style.body,color or "sub")
        if b then c:hudLabel(split,y,c.panelWidth-split-style.inset,style.row,b,style.body,"text","RIGHT") end
        y=y+style.row
        return label
    end
    if m then
        local honor,rp,elapsed,value=battleGains(m,d)
        local stripY=headerHeight-stripHeight
        local timeY=cfg.showReputation and reputationBar(c,m,stripY,elapsed,cfg) or stripY
        if timeY>stripY then
            y=timeY+stripHeight+6
        end
        gainStrip(c,timeY,honor,rp,elapsed,true,timer,tint,m.ended and m)
        if not small or m.result then
            c:art("Tile",0,timeY+stripHeight,c.panelWidth,2,"506887",-2)
        end
        if valley then
            if small then O.avHeader(c,m) end
        elseif bars then
            if small or scenic(title)=="Dusk" then c:label(style.inset,style.header,math.floor(c.panelWidth/2)-14,style.strip,bars,style.body,"gold") end
            if small and live then O.smallEstimate(c,m,style.header) end
        end
        local hasPanel=live and not small and scenic(title)~="Dusk"
        if hasPanel then y=O.draw(c,m,y,scoreOnly) end
        if view==2 and not scoreOnly and not hasPanel then
            local hint,objective=advice(m.map)
            if m.alliance or m.horde then row("Alliance / Horde",val(m.alliance).."  /  "..val(m.horde),"blue","Players") end
            if not hasPanel then row(objective,nil,"gold","Maps") end
            for j,point in ipairs((not hasPanel or scenic(title)=="Frost") and m.markers or {}) do
                if j>6 then break end
                row(point.name,(point.state~="Alliance" and point.state~="Horde") and point.state or nil,point.state=="Alliance" and "blue" or point.state=="Horde" and "red" or "gold")
            end
            if #m.events==0 then row(hint)
            else
                for j=#m.events,math.max(1,#m.events-2),-1 do
                    local e=m.events[j]
                    local label=row(clock(time()-e.at).."  "..e.text,nil,"mint")
                    if label:IsTruncated() then c:hit(12,y-style.row,c.panelWidth-24,style.row,nil,e.text) end
                end
            end
        end
        if m.result then return matchStats(c,y,m,value,small)+6 end
    else
        if duel then row(GetRealZoneText(),clock(time()-duel)) end
        local split=math.floor(c.panelWidth/2)+28
        local left=style.titleX+style.rowInset
        for index,q in ipairs(P.queues) do
            local tint=q.ready and "mint" or statColors.queue
            c:hudRow(style.rowInset,y,c.panelWidth-2*style.rowInset,index,q.ready)
            c:icon("Clock",style.inset+style.rowInset,y+(style.row-style.icon)/2,style.icon,tint)
            c:hudLabel(left,y,split-left-style.gap,style.row,q.map,style.body,"text")
            local wait=q.ready and "Enter now" or clock(q.wait).." / "..clock(q.estimate)
            c:hudLabel(split,y,c.panelWidth-split-style.inset,style.row,wait,style.value,tint,"RIGHT")
            y=y+style.step
        end
        return #P.queues>0 and y-style.gap+6 or duel and y+6 or headerHeight
    end
    return small and y-6 or y+6
end
hud=function()
    detachedAnnouncements()
    local f=P.hud
    O.beginCalls()
    if P.uiHidden or not L.visible(1) or P.cfg.hidden then
        O.endCalls()
        -- Never leave secure call buttons floating over an invisible HUD.
        if not O.callsActive() then f:Hide() end
        return
    end
    P.metrics.renders=P.metrics.renders+1
    f:Show()
    f.ui:begin()
    local height=P.drawHUD(f.ui,P.d.live or P.summary,P.view,P.cfg)
    f.ui:finish()
    O.endCalls()
    f:SetHeight(height)
end

local profile,profileKey
local function character() return profile or P.d end
local function displayName(d,key) return d.displayName or key:gsub("%-$","") end
local function mapTotals(scene)
    if not profile then return A.mapTotals(scene) end
    local stats=profile.mapStats and profile.mapStats[scene]
    if stats then return stats.games,stats.wins end
end
local function profileRep(scene)
    if not profile then return reputation(scene) end
    local stats=profile.mapStats and profile.mapStats[scene]
    if stats and stats.rep then return unpack(stats.rep,1,5) end
end
function P.saveProfile()
    local d=P.d
    d.rank,d.step,d.threshold=P.rank,P.step,P.threshold
    d.sessionStart=P.start
    d.week,d.cap=P.week,P.cap
    d.level,d.money=read(UnitLevel,"player"),read(GetMoney)
    d.equipped={}
    for i=1,18 do d.equipped[i]=read(GetInventoryItemLink,"player",i) or read(GetInventoryItemID,"player",i) end
    d.mapStats=d.mapStats or {}
    for _,scene in ipairs({"All","Frost","Basin","Pines","Isles"}) do
        local stats=d.mapStats[scene] or {}
        local games,wins=A.mapTotals(scene)
        stats.games,stats.wins=games or stats.games,wins or stats.wins
        if markIDs[scene] then
            local rep={reputation(scene)}
            if rep[1] then stats.rep=rep end
            stats.marks=markCount(markIDs[scene]) or stats.marks
        end
        d.mapStats[scene]=stats
    end
end
local periods={"Session","Today","7 days","30 days","All time"}
local period,gear=5,nil
local G={}
local function stamp(t) return date("%d %b  %H:%M",t) end
local function show(page,tab,guid)
    if L.draft then L.close(false,true) end
    if P.uiHidden then P.uiHidden=nil; P.render() end
    if page then I.external(page,tab,guid) end
    P.window:Show()
    P.refresh()
end
local function run(txt) SlashCmdList.FOREVERPVPCONTROL(txt) end
local function honorText(m)
    return (m.honorGained==nil and m.matchHonor and "~" or "")..digits(A.honor(m))
end
local ranks={"Tabard","PvP trinket","Cloak","Necklace","Combat potions","Tabard","Battle standard","Epic wrists and belt","Epic boots","Epic gloves","Mounts","Epic legs and shoulders","Epic chest and helm","Epic weapons"}
local function rate(games,wins)
    if games and wins and games>0 and wins<=games then return fmt("%.0f%%",100*wins/games) end
    return "—"
end

-- Only All time can use the client's cumulative counters. Keep the
-- denominator for saved win rates limited to decided matches.
local function battleRecord(summary,scene)
    if period==5 then
        local games,wins=mapTotals(scene)
        if games and wins and wins>=0 and wins<=games then
            return wins,games-wins,rate(games,wins),games,true
        end
    end
    return summary.w,summary.l,summary.rate,summary.n,false
end

local mapNames={Frost="Alterac Valley",Pines="Warsong Gulch",Basin="Arathi Basin",Isles="Darkspear Islands"}
local tierNames={[0]="All rewards",[5]="Friendly",[6]="Honored",[7]="Revered",[8]="Exalted",[9]="Quests"}
local function selectedClass()
    if gear.classIndex==0 then return nil end
    return classes[gear.classIndex] or character().classToken
end
local function balance(scene)
    if not profile then return markCount(markIDs[scene]) end
    local stats=profile.mapStats and profile.mapStats[scene]
    return stats and stats.marks
end
local function standing(scene)
    local _,label=profileRep(scene)
    for t=1,8 do
        if label and (label==tierNames[t] or label==_G["FACTION_STANDING_LABEL"..t] or label=="Standing "..t) then return t end
    end
end
function G.rewardStanding(scene)
    if gear.standings[scene]==nil then gear.standings[scene]=standing(scene) or -1 end
    return gear.standings[scene]
end
-- The fifth result is the required character level, not the item's level.
function G.requiredLevel(e)
    if not e.rank or e.base or e.rank==0 then return e.level end
    local _,_,_,_,level=read(C_Item and C_Item.GetItemInfo or GetItemInfo,e.id)
    if type(level)=="number" and level>=0 then return level end
    if not e.level then UI.requestItem(e.id) end
    return e.level
end
local function requirement(e)
    local req=e.tier and tierNames[e.tier] or e.rank and e.rank>0 and ("Rank "..e.rank)
    if P.cfg.showShort~=false then
        local red=UI.palette.red
        local rank=(profile or P).rank
        if e.tier and e.tier>=5 and e.tier<=8 then
            local current=G.rewardStanding(e.scene)
            if current>=0 and current<e.tier then
                req="|cff"..red.."Missing "..req.." reputation|r"
            end
        elseif not e.tier and e.rank and e.rank>0 and rank and rank<e.rank then
            req="|cff"..red.."Missing "..req.."|r"
        end
    end
    local level=G.requiredLevel(e)
    if level and level>0 then return (req and req.."   •   " or "").."Level "..level end
    if e.rank and not level then return req.."   •   Level unknown" end
    return req or "Honor gear"
end
local function favorite(id)
    local d=character()
    d.favorites=d.favorites or {}
    local found
    for i,v in ipairs(d.favorites) do
        if v==id then found=i; break end
    end
    if found then table.remove(d.favorites,found) else table.insert(d.favorites,1,id) end
    if d==P.d then P.itemIndicators.refresh() end
    P.refresh()
end
local function coins(m)
    return fmt("%dg %ds %dc",math.floor(m/10000),math.floor(m/100)%100,m%100)
end
local slots={"All slots","Head","Shoulders","Chest","Wrists","Hands","Waist","Legs","Feet","Neck","Back","Rings","Trinkets","Weapons","Off-hand","Other"}
local slotFor={HEAD=2,SHOULDER=3,CHEST=4,ROBE=4,WRIST=5,HAND=6,WAIST=7,LEGS=8,FEET=9,
    NECK=10,CLOAK=11,FINGER=12,TRINKET=13,WEAPON=14,WEAPONMAINHAND=14,["2HWEAPON"]=14,
    RANGED=14,RANGEDRIGHT=14,THROWN=14,WEAPONOFFHAND=15,SHIELD=15,HOLDABLE=15}
local function location(id)
    local _,_,_,loc=read(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,id)
    if loc then
        local key=loc:gsub("^INVTYPE_","")
        return slotFor[key] or 16,key
    end
end
function G.slotLabel(id) return slots[location(id)] or "—" end
G.specs={PRIEST={"Holy","Shadow"},PALADIN={"Holy","Retribution"},DRUID={"Balance","Feral","Restoration"},SHAMAN={"Elemental","Enhancement","Restoration"}}
G.armor={WARRIOR=4,PALADIN=4,HUNTER=3,SHAMAN=3,DRUID=2,ROGUE=2,MAGE=1,PRIEST=1,WARLOCK=1}
-- Weapon subclasses by proficiency, independent of the logged-in class.
G.weapons={WARRIOR={0,1,2,3,4,5,6,7,8,10,13,15,16,18},PALADIN={0,1,4,5,6,7,8},
 HUNTER={0,1,2,3,6,7,8,10,13,15,16,18},SHAMAN={0,1,4,5,10,13,15},DRUID={4,5,10,13,15},
 ROGUE={0,2,3,4,7,13,15,16,18},MAGE={7,10,15,19},WARLOCK={7,10,15,19},PRIEST={4,10,15,19}}
function G.allowed(e,class)
    if not class then return true end
    if e.class and e.class~=class then return false end
    local spec=P.rewards.specialty[e.id]
    if spec and gear.spec and spec~=gear.spec then return false end
    if e.class or not G.armor[class] then return true end
    local api=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if not api then return true end
    local kind,sub,slot=read(function()
        local _,_,_,loc,_,k,t=api(e.id)
        return k,t,loc
    end)
    if kind==4 and sub then
        if sub>=1 and sub<=4 then return sub<=G.armor[class] or slot=="INVTYPE_CLOAK" end
        if sub==6 then return class=="WARRIOR" or class=="SHAMAN" or class=="PALADIN" end
        if sub>=7 and sub<=9 then return class==({"PALADIN","DRUID","SHAMAN"})[sub-6] end
    elseif kind==2 and sub and sub~=14 and sub~=20 then
        for _,id in ipairs(G.weapons[class]) do if id==sub then return true end end
        return false
    end
    return true
end
-- Item level is a comparison, not a stat weight. Use the lower equipped ring
-- or trinket, and never compare an offline character with the live player's gear.
local inventory={HEAD=1,NECK=2,SHOULDER=3,CHEST=5,ROBE=5,WAIST=6,LEGS=7,FEET=8,
    WRIST=9,HAND=10,FINGER=11,TRINKET=13,CLOAK=15,WEAPON=16,WEAPONMAINHAND=16,
    ["2HWEAPON"]=16,WEAPONOFFHAND=17,SHIELD=17,HOLDABLE=17,RANGED=18,RANGEDRIGHT=18,THROWN=18}
function G.itemLevel(id)
    if not id then return end
    local level=read(C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo,id)
    if not level then
        local _,_,_,base=read(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
        level=base
    end
    if type(level)=="number" and level>0 then return level end
end
function G.gain(e)
    local _,key=location(e.id)
    local slot=inventory[key]
    if not slot or (e.class and e.class~=character().classToken) then return end
    local current=gear.equipped[slot]
    if current==nil then
        for index=slot,(slot==11 or slot==13) and slot+1 or slot do
            local item
            if profile then item=profile.equipped and profile.equipped[index]
            else item=read(GetInventoryItemLink,"player",index) or read(GetInventoryItemID,"player",index) end
            local level=G.itemLevel(item)
            if level then current=math.min(current or level,level) end
        end
        gear.equipped[slot]=current or false
    end
    if not current then return end
    local level=G.itemLevel(e.id)
    if not level then return end
    if level>current then return level-current end
end
function G.affordable(e)
    local cost=P.rewards.cost(character(),e)
    if not cost or cost.incomplete or e.quest then return false end
    return (cost.honor==0 or (character().honor or -1)>=cost.honor)
        and (cost.marks==0 or (gear.balances[cost.mark] or -1)>=cost.marks)
        and ((cost.money or 0)==0 or (gear.money or -1)>=cost.money)
end
function G.unlocked(e)
    if e.quest then return false end
    if e.rank and e.rank>0 and ((profile or P).rank or -1)<e.rank then return false end
    local level=G.requiredLevel(e)
    if e.rank and not level then return false end
    if level and level>0 and (gear.level or -1)<level then return false end
    if e.tier and e.tier>=5 and e.tier<=8 then
        return G.rewardStanding(e.scene)>=e.tier
    end
    return true
end
function G.filter(items,ranks)
    local result={}
    local class=selectedClass()
    gear.equipped,gear.balances,gear.standings={},{},{}
    if profile then gear.level,gear.money=profile.level,profile.money
    else gear.level,gear.money=read(UnitLevel,"player"),read(GetMoney) end
    if gear.afford then
        for _,scene in ipairs(markOrder) do gear.balances[markIDs[scene]]=balance(scene) end
    end
    for _,e in ipairs(items) do
        if (not ranks or ranks[e.rank]) and G.allowed(e,class) then
            local ok=true
            if gear.slot and gear.slot>1 then ok=location(e.id)==gear.slot end
            if ok and (not gear.afford or G.affordable(e)) and (not gear.unlocked or G.unlocked(e)) then
                result[#result+1]=e
            end
        end
    end
    return result
end
function G.entries(book,favorites)
    if favorites then return favorites end
    if gear.scope=="ranks" then return book.ranked end
    if gear.scope=="sets" then return book.sets[selectedClass() or character().classToken] or {} end
    if gear.scope=="honor" then return book.honor end
    local groups=book.maps[gear.scene]
    if gear.tier~=0 then return groups[gear.tier] or {} end
    local entries,seen={},{}
    for tier=5,9 do
        for _,item in ipairs(groups[tier] or {}) do
            if not seen[item.id] then entries[#entries+1]=item; seen[item.id]=true end
        end
    end
    return entries
end
function G.rankGoal(s)
    local r=profile or P
    local nextRank=r.rank and r.rank+1
    local title,progress="Rank rewards","Rank progress unavailable"
    local reward,estimate
    if nextRank and ranks[nextRank] then
        title,reward="Next reward",ranks[nextRank]
        progress="Unlocks at Rank "..nextRank
        if r.threshold and r.step then
            local remaining=math.max(0,r.threshold-r.step)
            progress=digits(remaining).." RP to Rank "..nextRank
            if s.rpHour and s.rpHour>0 then
                local minutes=math.ceil(60*remaining/s.rpHour)
                estimate=fmt("~%dh %02dm in battle",math.floor(minutes/60),minutes%60)
            end
        end
    elseif r.rank==14 then
        title,progress="Rank 14","Highest rank reached"
    end
    return title,progress,reward,estimate
end
function G.mapEntries(s)
    local maps,names={},{}
    for _,name in ipairs(A.maps(s)) do names[scenic(name)]=name end
    for i,scene in ipairs(markOrder) do
        local name=names[scene] or mapNames[scene]
        local entry={scene=scene,name=name,id=markIDs[scene],summary=s.byMap[name] or A.empty}
        entry.marks=balance(scene)
        entry.wins,entry.losses,entry.rate,entry.games,entry.lifetime=battleRecord(entry.summary,scene)
        entry.faction,entry.tier,entry.rep,entry.detail,entry.amount=profileRep(scene)
        maps[i]=entry
    end
    return maps
end
function P.world.navigate(tab,guid)
    if guid then profile,profileKey=nil,nil end
    show("world",tab,guid)
end
-- Field of Honor, quest IDs 96912–96921. Week 9 is Wowhead quest 96920.
-- Prefer live objectives and counts over the fallback descriptions.
G.weeks={
    {"Win 10 duels",500,"Duels"},
    {"Complete 3 Warsong Gulch battles",500,"WSG battles"},
    {"Kill 25 enemy players in Warsong Gulch",500,"WSG kills"},
    {"Complete 3 Arathi Basin battles",750,"AB battles"},
    {"Kill 25 enemy players in Arathi Basin",750,"AB kills"},
    {"Complete 3 Darkspear Islands battles",750,"DI battles"},
    {"Kill 25 enemy players on Darkspear Islands",750,"DI kills"},
    {"Kill 25 players in the Gurubashi Arena battle ring",1000,"Arena kills"},
    {"Kill 200 players in Alterac Valley",1000,"AV kills"},
    {"Gadgetzan • Objective unconfirmed",nil,"Gadgetzan"},
}

-- The last weekly task has no verified static reward. Use the client's
-- actual currency amount whenever the quest data is available.
local function questRP(id)
    local currencies=read(C_QuestInfoSystem and C_QuestInfoSystem.GetQuestRewardCurrencies,id)
        or read(C_QuestLog and C_QuestLog.GetQuestRewardCurrencies,id)
    if currencies then
        return read(function()
            for _,reward in ipairs(currencies) do
                if reward.currencyID==3468 then return reward.totalRewardAmount end
            end
        end)
    end
end
function G.questStatus(id)
    if profile then return "Log in to check","dim" end
    local q=C_QuestLog or {}
    local done=read(q.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted,id)
    if done then return "Completed","mint",nil,true end
    local index=read(q.GetLogIndexForQuestID or GetQuestLogIndexByID,id)
    if read(q.IsOnQuest,id) or index and index>0 then
        local objectives=read(q.GetQuestObjectives,id)
        local objective=objectives and objectives[1]
        local description=objective and objective.text
        if read(q.ReadyForTurnIn,id) or read(q.IsComplete,id) then
            return "Ready to turn in","mint",description
        end
        if objective and objective.numRequired and objective.numRequired>0 and objective.numFulfilled then
            return fmt("%d / %d",objective.numFulfilled,objective.numRequired),"text",description,nil,objective.numFulfilled/objective.numRequired
        end
        if index and index>0 and not description then
            local text,_,finished=read(GetQuestLogLeaderBoard,1,index)
            if finished and read(GetNumQuestLeaderBoards,index)==1 then
                return "Ready to turn in","mint",text
            end
            return "In progress","text",text
        end
        return "In progress","text",description
    end
    if done==nil then return "Unknown","dim" end
    return "—","sub"
end

-- Use the client's quest hyperlink and the player's current draft/channel.
-- Never send a message or substitute a different week for a missing link.
function G.linkQuest(q,button)
    if not q or button~="LeftButton" or not read(IsShiftKeyDown) then return false end
    local link=read(GetQuestLink,q.id)
    if not link or link=="" then
        print("PvP Arsenal • No quest link available. Check that the quest is in your log.")
        return true
    end
    local chat=ChatFrameUtil or {}
    local insert=chat.InsertLink or ChatEdit_InsertLink
    local open=chat.OpenChat or ChatFrame_OpenChat
    if insert and insert(link) then return true end
    if open and not read(chat.GetActiveWindow or ChatEdit_GetActiveWindow) then
        open(link)
    else
        print("PvP Arsenal • Open chat and make room for the quest link.")
    end
    return true
end

-- Read once per dashboard refresh so the header and quest page agree.
function G.readQuests()
    local rows,active,completed,unknown={},nil,0,false
    for i in ipairs(G.weeks) do
        local id=96911+i
        local status,color,description,done,pct=G.questStatus(id)
        rows[i]={id=id,status=status,color=color,description=description,pct=status=="Ready to turn in" and 1 or pct}
        if done then completed=completed+1
        elseif status=="Unknown" then unknown=true
        elseif not profile and status~="—" then
            active=i
        end
    end
    G.questSummary=profile and "Log in to check progress" or unknown and "Progress unavailable"
        or completed.." / "..#G.weeks.." completed"
    if active then rows[active].current=true end
    return rows,active,completed,unknown
end
function G.openQuestMap()
    local mapID=1446 -- Classic Tanaris
    read(OpenWorldMap,mapID)
    local map=WorldMapFrame
    if map and map.SetMapID then
        if not map:IsShown() then read(ShowUIPanel,map) end
        read(map.SetMapID,map,mapID)
        local scroll=map.ScrollContainer
        local canvas=scroll and read(scroll.GetCanvas,scroll)
        if canvas and map:IsShown() and read(map.GetMapID,map)==mapID then
            if not G.questPin then
                local anchor=CreateFrame("Frame",nil,canvas)
                anchor:SetSize(1,1)
                G.questAnchor=anchor
                local pin=CreateFrame("Frame",nil,anchor)
                pin:SetPoint("CENTER",anchor,"CENTER")
                G.questPin=pin
                pin:SetSize(26,26)
                pin:SetFrameLevel(canvas:GetFrameLevel()+50)
                local icon=pin:CreateTexture(nil,"OVERLAY")
                icon:SetAllPoints()
                icon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
                local name=pin:CreateFontString(nil,"OVERLAY","GameFontNormal")
                name:SetPoint("TOP",pin,"BOTTOM",0,-2)
                name:SetText("Wizzik Dustfizz")
                pin:SetScript("OnUpdate",function(self)
                    if map:GetMapID()~=mapID then self:Hide(); return end
                    local scale=canvas:GetEffectiveScale()
                    if scale~=self.lastScale then
                        self:SetScale(UIParent:GetEffectiveScale()/scale)
                        self.lastScale=scale
                    end
                end)
                map:HookScript("OnHide",function() pin:Hide() end)
            end
            G.questAnchor:ClearAllPoints()
            G.questAnchor:SetPoint("CENTER",canvas,"TOPLEFT",canvas:GetWidth()*.518,-canvas:GetHeight()*.272)
            G.questPin:Show()
            P.window:Hide()
            return
        end
    end
    print("PvP Arsenal • Wizzik Dustfizz — Gadgetzan, Tanaris (51.8, 27.2)")
end

G.filterKeys={"classIndex","spec","slot","afford","unlocked","ranks"}
function G.book(state,filterKey)
    local d=character()
    local book=P.rewards.browser(d.team or P.team,reputationIDs,markIDs,markOrder)
    -- Header lookups must leave the active gear filters untouched.
    if not state then return book end
    gear=state
    if not gear.transient and P.cfg.remember~=false then
        filterKey=filterKey or "gearFilters"
        local filters=d[filterKey] or {}
        d[filterKey]=filters
        if not gear.initialized then
            filters.query=nil
            for _,key in ipairs(G.filterKeys) do gear[key]=filters[key] end
            gear.initialized=true
        else
            for _,key in ipairs(G.filterKeys) do filters[key]=gear[key] end
        end
    end
    return book
end
I.catalog={open=G.book,logic=G,entries=G.entries,selectedClass=selectedClass,
    slots=slots,tierNames=tierNames,coins=coins,requirement=requirement,favorite=favorite}
function G.rankTip(tip,remaining,amount,left)
    if remaining and remaining>0 then
        local rate=A.summary(5,profile).rpHour
        if rate and rate>0 then
            local minutes=math.ceil(60*remaining/rate)
            tip=tip.."|n"..T.field("Estimated battle time",fmt("%dh %02dm",math.floor(minutes/60),minutes%60),"duration")
                .."|nBased on "..digits(rate).." rank points/hour across recorded battles. Excludes queues."
        end
    end
    if amount then
        tip=tip.."|n"..T.field(profile and "Last saved weekly RP" or "Weekly RP",amount,"rp").."|n"..digits(left).." remaining"
    end
    return tip
end

function P.openHome()
    show("home")
end

function G.snapshot()
    local d,r=character(),profile or P
    local s=A.summary(period,profile)
    local elapsed=not profile and P.start and time()-P.start
    local title,progress,reward,estimate=G.rankGoal(s)
    local amount,left=weekly(r)
    local remaining=r.threshold and r.step and math.max(0,r.threshold-r.step)
    local tip=remaining and digits(remaining).." rank points remaining" or "Rank progress unavailable"
    if r.rank and r.rank>=14 then tip,remaining="Highest rank reached",nil end
    local characters,selectedCharacter={}
    for key,entry in pairs(P.db.characters) do
        local class=classIndex[entry.classToken]
        local row={team=entry.team,race=entry.race,sex=entry.sex,name=displayName(entry,key),selected=entry==d,
            className=classNames[class],classColor=classColors[class],rank=(entry==P.d and P or entry).rank,
            choose=function()
                if entry==character() then P.refresh(); return end
                profile,profileKey=nil,nil
                if entry~=P.d then profile,profileKey=entry,key end
                gear=nil
                I.characterChanged()
            end}
        characters[#characters+1]=row
        if row.selected then selectedCharacter=row end
    end
    table.sort(characters,function(a,b) return a.name<b.name end)
    local rows,active,completed,unknown=G.readQuests()
    for i,row in ipairs(rows) do
        row.week,row.title,row.short=i,row.description or G.weeks[i][1],G.weeks[i][3]
        local points=not profile and questRP(row.id)
        if type(points)~="number" or points<=0 then points=G.weeks[i][2] end
        row.reward=points and "+"..digits(points).." RP" or "—"
    end
    return {
        name=displayName(d,profileKey or P.key),characters=characters,selectedCharacter=selectedCharacter,d=d,offline=not not profile,
        session=not profile and A.summary(1) or nil,sessionStarted=elapsed~=nil,
        sessionHonorHour=hourly(P.earned,elapsed),sessionRPHour=hourly(P.earnedRP,elapsed),
        period=period,periods=periods,setPeriod=function(i) period=i; I.periodChanged() end,
        rank=r.rank,step=r.step,threshold=r.threshold,honor=d.honor,honorCap=P.honorCap or 25000,rp=d.rp,weekly=amount,
        rankTip=G.rankTip(tip,remaining,amount,left),
        goal={title=title,progress=progress,reward=reward,estimate=estimate},
        s=s,maps=G.mapEntries(s),digits=digits,stamp=stamp,clock=clock,honorText=honorText,
        record=function(summary,scene)
            local w,l,rate,n,lifetime=battleRecord(summary,scene)
            return n,w,l,rate,lifetime
        end,
        questCompletion=not profile and not unknown and completed/#rows or nil,
        quests=rows,currentQuest=rows[active],linkQuest=G.linkQuest,questSummary=G.questSummary,questMap=G.openQuestMap,run=run,diagnostics=G.diagnostics,
    }
end

function P.refresh()
    P.last=time()
    P.metrics.pages=P.metrics.pages+1
    I.draw(P.window,G.snapshot())
end
function P.render()
    if L.draft then return L.update() end
    if L.moving then return end
    if P.d.live and not P.minimap:IsShown() then P.minimap:Show() end
    if P.minimap.dimmed~=(not not P.uiHidden) then
        P.minimap.dimmed=not not P.uiHidden
        P.minimap:SetAlpha(P.uiHidden and .65 or 1)
    end
    hud()
    -- Resolve the parent first so the tracker binds click targets at its final position.
    local afterTracker=P.cfg.callAttached and P.cfg.callDock and P.cfg.callDock.parent==3
    if P.cfg.callAttached and not afterTracker then L.place(P.announcementPanel,2,P.cfg) end
    P.world.draw()
    if afterTracker then L.place(P.announcementPanel,2,P.cfg) end
    refreshTeams()
    if P.window:IsShown() and I.changed() then P.refresh() end
end
function P.place()
    for i,frame in ipairs({P.hud,P.announcementPanel}) do
        frame.ui.panelWidth=L.width(i,P.cfg)
        frame:SetWidth(frame.ui.panelWidth)
    end
    if P.world and P.world.panel and not P.world.pinned then P.world.panel:ClearAllPoints() end
    L.place(P.hud,1,P.cfg)
    L.place(P.announcementPanel,2,P.cfg)
end
toggle=function()
    if P.window:IsShown() then P.window:Hide()
    else show() end
end
-- Temporary visibility is independent of the saved gameplay panel preference.
local function toggleUI()
    if L.draft then L.close(false) end
    local previous=P.uiHidden
    if previous then
        P.uiHidden=nil
        if previous.window then P.window:Show(); P.refresh() end
        if previous.teams and previous.teams==P.d.live and not previous.teams.result then openTeams() end
        if previous.copy then P.copy:Show() end
    else
        P.uiHidden={window=P.window:IsShown(),teams=P.teams and P.teams:IsShown() and P.d.live,
            copy=P.copy and P.copy:IsShown()}
        P.window:Hide()
        if P.teams then P.teams:Hide() end
        if P.copy then P.copy:Hide() end
        P.world.menu:Hide()
    end
    P.render()
end
-- Practice shares the helmet and click bindings, without the live handlers.
function I.makeMinimapButton(parent,name)
    local b=CreateFrame("Button",name,parent)
    b:SetSize(32,32)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    UI.canvas(b):helmet(0,0)
    b:SetHighlightTexture("Interface/Minimap/UI-Minimap-ZoomButton-Highlight")
    return b
end
local function minimapButton()
    -- Keep the rim anchor without inheriting the minimap's visibility in battlegrounds.
    local b=I.makeMinimapButton(UIParent,"ForeverPvPMinimapButton")
    P.minimap=b
    b:SetFrameStrata("HIGH")
    b:SetFrameLevel(Minimap:GetFrameLevel()+10)
    b:SetClampedToScreen(true)
    b:RegisterForDrag("LeftButton")
    local function place(angle)
        b:ClearAllPoints()
        b:SetPoint("CENTER",Minimap,"CENTER",math.cos(angle)*Minimap:GetWidth()/2,
            math.sin(angle)*Minimap:GetHeight()/2)
    end
    local function position()
        place(P.cfg.minimapAngle or -2.35)
    end
    b:SetScript("OnShow",position)
    position()
    b:Show()
    function P.resetMinimap()
        P.cfg.minimapAngle=nil
        position()
        b:Show()
    end
    b:SetScript("OnClick",function(_,key)
        P.actions.note(key=="RightButton" and "Minimap visibility" or "Minimap dashboard")
        GameTooltip:Hide()
        if key=="RightButton" then toggleUI()
        else toggle() end
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
        T.title(GameTooltip,"PvP Arsenal")
        T.pair(GameTooltip,"Left-click","Open dashboard","violet")
        T.pair(GameTooltip,"Right-click",P.uiHidden and "Show PvP Arsenal" or "Hide PvP Arsenal","violet")
        T.pair(GameTooltip,"Drag","Move button","violet")
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    b:SetScript("OnDragStart",function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate",function()
            local x,y=GetCursorPosition()
            local cx,cy=Minimap:GetCenter()
            local scale=Minimap:GetEffectiveScale()
            if cx and cy then
                P.cfg.minimapAngle=math.atan2(y/scale-cy,x/scale-cx)
                place(P.cfg.minimapAngle)
            end
        end)
    end)
    b:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
end
function P.openBattleSettings()
    show("settings",1)
end

function P.setup()
    P.cfg.design=nil -- Retire the saved interface selection on upgrade.
    P.itemIndicators.setup(markIDs,markOrder)
    local h=fixedPanel("ForeverPvPHUD",O.hudWidth,140)
    P.hud=h
    UI.hudLayer(h,1)
    h.ui=UI.canvas(h,true)
    local calls=fixedPanel("ForeverPvPAnnouncements",O.announcementWidth,O.announcementHeaderHeight)
    P.announcementPanel=calls
    calls.ui=UI.canvas(calls,true)
    UI.hudLayer(calls,1)
    calls:Hide()
    P.place()
    h:SetScript("OnMouseUp",function(_,b)
        if b=="RightButton" then P.openBattleSettings() end
    end)
    local width,height=P.studio.width,P.studio.height
    local f=panel("ForeverPvPWindow",width,height)
    P.window=f
    f.filterMenu=false
    f:SetScript("OnHide",function()
        if f.filterMenu then f.filterMenu:Hide() end
    end)
    P.world.setup(fixedPanel)
    L.setup(panel,P.drawHUD,drawCalls,openTeams)
    f.ui=UI.canvas(f)
    f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:Hide()
    I.applyDashboardScale()
    for _,event in ipairs({"UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do
        if not pcall(f.RegisterEvent,f,event) then table.insert(P.unavailable,event) end
    end
    f:SetScript("OnEvent",function()
        I.applyDashboardScale()
        if f:IsShown() then P.refresh() end
    end)
    table.insert(UISpecialFrames,"ForeverPvPWindow")
    -- Escape can restore the dashboard when it closes the editor.
    table.insert(UISpecialFrames,"ForeverPvPLayout")
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,delta) I.scroll(delta) end)
    minimapButton()
end

local function copyReport(title,out)
    if not P.copy then
        local f=panel("ForeverPvPCopy",600,310)
        f:SetPoint("CENTER"); f:SetFrameStrata("FULLSCREEN_DIALOG")
        f.heading=label(f,15,-14,500)
        f.heading:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",16,"")
        button(f,540,-8,45,"X",function() f:Hide() end)
        local scroll=CreateFrame("ScrollFrame",nil,f)
        scroll:SetPoint("TOPLEFT",14,-42); scroll:SetSize(570,250)
        local edit=CreateFrame("EditBox",nil,scroll)
        edit:SetMultiLine(true); edit:SetFontObject(ChatFontNormal); edit:SetSize(560,245)
        scroll:SetScrollChild(edit)
        edit:SetScript("OnEscapePressed",function() f:Hide() end)
        P.copy=f; f.edit=edit
    end
    P.copy.heading:SetTextColor(UI.rgb("sky"))
    P.copy.edit:SetTextColor(UI.rgb("sub"))
    P.copy.heading:SetText(title)
    P.copy:Show(); P.copy.edit:SetText(table.concat(out,"\n")); P.copy.edit:SetFocus(); P.copy.edit:HighlightText()
end
local function export()
    local out={"timestamp,map,result,seconds,queue,kb,hk,deaths,damage,healing,honor,netRP,personalSeconds,joinedLate,reputation,honorSource,observedHonor"}
    for _,m in ipairs(P.d.matches) do
        local r={m.ended,'"'..m.map:gsub('"','""')..'"',m.result}
        for _,k in ipairs({"duration","wait","killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained","rp"}) do
            r[#r+1]=A.stat(m,k) or ""
        end
        r[#r+1]=A.playTime(m) or ""
        r[#r+1]=m.joinedLate and 1 or 0
        r[#r+1]=m.repGained or ""
        r[#r+1]=m.honorGained and "scoreboard" or m.matchHonor and "estimated" or ""
        r[#r+1]=m.observedHonor or ""
        out[#out+1]=table.concat(r,",")
    end
    copyReport("Match CSV selected  •  Copy and paste into a file",out)
end
function G.diagnostics()
    local keys={"events","widgets","pois","scores","batches","scans","rosters","renders","requests","restricted","chatFailures","chatAttempts","chatEchoes","chatReadable","chatHidden","chatMatched","summaries","pages"}
    local out={"minute,"..table.concat(keys,",")}
    local log=P.d.performance
    for i=#log,1,-1 do
        local row=log[i]
        local values={date("%Y-%m-%d %H:%M:%S",row.at)}
        for _,k in ipairs(keys) do values[#values+1]=row[k] or 0 end
        out[#out+1]=table.concat(values,",")
    end
    if #P.unavailable>0 then
        out[#out+1]=""
        out[#out+1]="Unavailable game events"
        for _,name in ipairs(P.unavailable) do out[#out+1]=name end
    end
    local version=read(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata,addon,"Version")
    copyReport("PvP Arsenal "..(version or "?").."  •  Performance per minute, newest first",out)
end
SLASH_FOREVERPVPCONTROL1="/pvpa"
SlashCmdList.FOREVERPVPCONTROL=function(input)
    local cmd=input:match("^(%S*)")
    if P.tutorial.active then return P.tutorial.focus() end
    if not P.d then return end
    if cmd=="threats" then return P.world.diagnose() end
    if cmd=="edit" then
        if L.draft then L.close(false) else L.open() end
        return
    end
    if L.draft and cmd~="minimap" then
        if cmd=="live" then return L.close(false,true) end
        print("PvP Arsenal • Save or cancel your HUD changes first.")
        return
    end
    if P.uiHidden and (cmd=="export" or cmd=="blocked") then P.uiHidden=nil end
    if cmd=="tutorial" then return P.tutorial.start() end
    if cmd=="" then toggle()
    elseif cmd=="live" then return dismissSummary()
    elseif cmd=="undorepair" then
        local count=A.undoRepair(P.db)
        print("PvP Arsenal • Restored "..count.." matches across all characters.")
        if P.window:IsShown() then P.refresh() end
    elseif cmd=="session" then P.startSession()
    elseif cmd=="hud" then P.cfg.hidden=not P.cfg.hidden
    elseif cmd=="minimap" then P.resetMinimap()
    elseif cmd=="testalert" then
        local m=P.d.live or alertSample
        if P.uiHidden or (P.d.live and not L.visible(2)) or P.cfg.showAnnouncements==false or m.result or m.ended then
            print("PvP Arsenal • Battle Alerts is hidden here. Check Settings → Battle Alerts.")
            return
        end
        local samples={Basin="Farm 3 incoming",Pines="EFC mid",Isles="Ship 3 incoming",Frost="TP 3 incoming"}
        local text=samples[O.scene(m.map)]
        if not text or not O.report(m,text,nil,nil,"test") then
            print("PvP Arsenal • No test alert is available for this map.")
        end
    elseif cmd=="blocked" then copyReport("Blocked actions  •  Newest first",P.actions.report())
    elseif cmd=="debug" then show("settings",8)
    elseif cmd=="settings" then show("settings")
    elseif cmd=="export" then export()
    elseif cmd=="gear" then show("gear")
    else print(SLASH_FOREVERPVPCONTROL1.."  •  tutorial, hud, minimap, settings, debug, blocked, testalert, threats, edit, live, session, gear, export, undorepair") end
    P.render()
end
