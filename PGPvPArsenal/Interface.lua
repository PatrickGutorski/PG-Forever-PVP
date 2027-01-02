local _,P=...
local I={}
local T=P.UI.tooltip
P.interface=I
local W,A,L=P.world,P.analytics,P.layout
local read,fmt=P.read,string.format
-- The back stack stores filters, selection and scroll offsets for each page.
local stack,screen,wheel={}, {page="home",pages={}}
function I.pageName() return screen.page end
local function resetControls()
    if P.window.filterMenu then P.window.filterMenu:Hide() end
    local box=W.search
    box:ClearFocus()
    box:Hide()
    box:SetText(screen.query or "")
end
function I.reset()
    stack,screen,wheel={},{page="home",pages={}},nil
    resetControls()
end
local function route(page,data)
    if page=="home" then stack={}
    elseif page~=screen.page then
        if #stack>=16 then table.remove(stack,1) end
        stack[#stack+1]=screen
    end
    screen=data or {}
    screen.page,screen.pages=page,{}
    resetControls()
end
function I.external(page,tab,guid)
    if page=="world" then route(page,{tab=tab,guid=guid})
    elseif page=="settings" then route(page,{group=tab})
    else route(page) end
end
local function go(page,data)
    route(page,data)
    P.refresh()
end
local function redraw()
    screen.pages={}
    P.refresh()
end
I.periodChanged=redraw
local function back()
    screen=table.remove(stack) or {page="home",pages={}}
    resetControls()
    P.refresh()
end
function I.scroll(delta)
    if wheel then wheel(delta) end
end
local function slice(key,rows,capacity)
    local start=screen.pages[key] or 1
    if start>#rows then start=1 end
    local last=math.min(#rows,start+capacity-1)
    local function turn(first)
        return function() screen.pages[key]=first; P.refresh() end
    end
    local prev=start>1 and turn(math.max(1,start-capacity))
    local nextPage=last<#rows and turn(last+1)
    wheel=function(delta)
        if delta>0 then
            if prev then prev() end
        elseif nextPage then nextPage() end
    end
    return start,last,prev or nil,nextPage or nil
end
function I.searchChanged()
    screen.query=W.search:GetText() or ""
    redraw()
end
local searchVisible
local prompt
local function search(x,y,w,h,hint)
    local box=W.search
    searchVisible=true
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT",P.window,"TOPLEFT",x+5,-y)
    box:SetSize(w-10,h)
    if not prompt then
        prompt=box:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        prompt:SetPoint("LEFT",6,0)
        local font=STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
        box:SetFont(font,15,"")
        prompt:SetFont(font,14,"")
        prompt:SetTextColor(P.UI.rgb("dim"))
        box:SetScript("OnEditFocusGained",function() prompt:Hide() end)
        box:SetScript("OnEditFocusLost",function()
            if box:GetText()=="" then prompt:Show() end
        end)
    end
    prompt:SetText(P.L(hint or "Search by player"))
    if box:GetText()=="" and not box:HasFocus() then prompt:Show() else prompt:Hide() end
    box:Show()
end
local function contains(text)
    return not screen.query or screen.query=="" or text:lower():find(screen.query:lower(),1,true)
end

local names={"Killing blows","Honor kills","Damage","Healing","Honor"}
local function records(v,s)
    local result={}
    for i,key in ipairs(A.records) do
        local m=s.best[key]
        local value=m and (key=="honorGained" and v.honorText(m) or v.digits(A.stat(m,key))) or "—"
        result[i]={key=key,label=names[i],value=value,match=m}
    end
    return result
end
local function objectiveText(t)
    local list={}
    for k,n in pairs(t or {}) do list[#list+1]=T.field(k,n,"games") end
    table.sort(list)
    return #list>0 and "Objectives|n"..table.concat(list,"|n") or "No objectives recorded"
end
-- The period summary changes with the character or time range. Bookmark
-- toggles edit the existing reports, so invalidate the count separately.
local bookmarkSummary,bookmarkCount
local function maps(v)
    v.games,v.wins,v.losses,v.rate,v.lifetime=v.record(v.s,"All")
    local s=v.s
    v.bests=records(v,s)
    local ratio=s.d>0 and fmt("%.2f",s.k/s.d) or "—"
    v.performanceTip=table.concat({"Recorded activity",T.field("Complete scoreboards",s.played,"games"),
        T.field("Killing blows",v.digits(s.k),"killingBlows"),T.field("Honor kills",v.digits(s.hk),"honorableKills"),
        T.field("Deaths",v.digits(s.d),"deaths"),T.field("Killing blows per death",ratio),
        T.field("Reputation earned",v.digits(s.repGained),"repGained"),"",
        T.field("Battles with timed honor",s.timed,"honorGained"),T.field("Battles with timed RP",s.rpN,"rp")},"|n")

    v.series=A.series
    v.queued=P.cfg.farmQueue~=false
    v.toggleQueue=function() P.cfg.farmQueue=not v.queued; P.refresh() end
    local function best(key)
        local winner,rate,ties=A.bestFarm(v.s,key,v.queued)
        if not winner then return "No recorded pace" end
        local pace=P.UI.statText(key=="hour" and "honorGained" or "rp",v.digits(rate).."/h")
        return (ties>1 and ties.." maps tied" or winner).."  •  "..pace
    end
    v.bestHonor,v.bestRP=best("hour"),best("rpHour")
    for _,map in ipairs(v.maps) do
        local a=map.summary
        map.queue=v.clock(a.q>0 and a.wait/a.q)
        local pace=v.queued and a.farm or a
        map.rates={hour=pace.hour,rpHour=pace.rpHour,honorN=pace.honorN or pace.timed,rpN=pace.rpN}
        if map.scene==screen.scene then v.focus=map end
        map.bests=records(v,a)
        map.objectives=objectiveText(a.objectives)
    end
    v.records=function(entry,view) go("records",{scene=entry and entry.scene,view=view}) end
    v.map=function(entry) go("maps",{scene=entry and entry.scene}) end
    v.history=function(entry,view)
        local prev=stack[#stack]
        local scene=entry and entry.scene
        if screen.page=="match" and prev and prev.page=="history" and prev.scene==scene and not view then return back() end
        go("history",{scene=scene,view=view})
    end
    v.match=function(m,entry,view)
        go("match",{m=m,scene=entry and entry.scene or screen.scene,result=screen.result,view=view})
    end
    v.rewards=function(scope,entry,ready)
        local g={scope=scope,scene=entry and entry.scene,tier=0}
        if ready==true then g.afford,g.unlocked,g.transient=true,true,true end
        go("gear",{gear=g})
    end
    v.results,v.result={"All","Wins","Losses"},screen.result or 1
    v.setResult=function(i) screen.result=i; redraw() end
    v.filterMap=function(entry) screen.scene=entry and entry.scene; redraw() end
    if bookmarkSummary~=s then
        bookmarkSummary,bookmarkCount=s,0
        for _,m in ipairs(s.matches) do
            if m.bookmarked then bookmarkCount=bookmarkCount+1 end
        end
    end
    v.bookmarkCount=bookmarkCount
    -- Keep a bookmark on the saved report itself, so no second copy of the
    -- roster or separate index needs to be maintained across characters.
    v.toggleBookmark=function(m)
        m.bookmarked=not m.bookmarked or nil
        bookmarkSummary=nil
        P.refresh()
    end
    v.matches=(v.focus and v.focus.summary or v.s).matches
    if v.result>1 then
        local subset={}
        for _,m in ipairs(v.matches) do
            if m.result==(v.result==2 and "Win" or "Loss") then subset[#subset+1]=m end
        end
        v.matches=subset
    end
end
local function timeline(v,m,latest)
    local events=m.events or {}
    local start=m.duration and (m.ended or time())-m.duration
    local rows={}
    for i=1,math.min(latest or #events,#events) do
        local e=events[latest and #events-i+1 or i]
        local when=e.at and (start and e.at>=start and v.clock(e.at-start) or date("%H:%M:%S",e.at)) or "—"
        rows[i]={when=when,text=e.text or ""}
    end
    return rows
end
local function match(v)
    local m=screen.m or v.s.matches[1]
    v.m=m
    v.teams,v.team={"Both","Alliance","Horde"},screen.team or 1
    v.setTeam=function(i) screen.team=i; redraw() end
    v.roster,v.timeline,v.loadout={},{},{}
    v.itemLevel=I.catalog.logic.itemLevel
    if not m then return end
    local function rate(n)
        return n and m.duration and m.duration>0 and v.digits(math.floor(n*60/m.duration)) or "—"
    end
    for _,r in ipairs(m.rows or {}) do
        if v.team==1 or r.faction==3-v.team then
            v.roster[#v.roster+1]=setmetatable({name=r.name or "Unknown",
                tip=(r.name or "Player").."|n"..T.field("Damage per minute",rate(r.damageDone),"damageDone")
                    .."|n"..T.field("Healing per minute",rate(r.healingDone),"healingDone")},{__index=r})
        end
    end
    v.timeline=timeline(v,m)
    for _,i in ipairs({1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18,4,19}) do
        local item=m.links and m.links[i] or m.gear and m.gear[i]
        if item then v.loadout[#v.loadout+1]={key=item,slot=i} end
    end
    local tips={m.map,v.stamp(m.ended),T.field("Duration",v.clock(m.duration),"duration"),
        T.field("Queue",v.clock(m.wait),"queue"),A.honorTip(m),T.field("Rank points",v.digits(m.rp),"rp"),
        T.field("Reputation",v.digits(m.repGained),"repGained"),"",objectiveText(m.objectives)}
    if m.level then tips[#tips+1]="Level "..m.level end
    if m.joinedLate then tips[#tips+1]="Late join • "..v.clock(A.playTime(m)).." played" end
    for _,r in ipairs(m.items or {}) do
        tips[#tips+1]=(read(C_Item and C_Item.GetItemInfo or GetItemInfo,r.id) or "Item #"..r.id).." × "..r.count
    end
    for id,n in pairs(m.rewards or {}) do
        local data=read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,id)
        tips[#tips+1]=(data and read(function() return data.name end) or "Currency "..id).."  "..n
    end
    for _,p in ipairs(m.markers or {}) do tips[#tips+1]=p.name.."  "..(p.state or "") end
    v.matchTip=table.concat(tips,"|n")
end

local function world(v)
    local d,tab=v.d,screen.tab or 1
    local list,rows=W.list(d),{}
    v.worldTab,v.enemies,v.filtered=tab,rows,screen.guid~=nil
    v.reasons=W.reasons
    local function add(e,r)
        if not e.name or not e.guid or not contains(e.name) then return end
        local saved=list[e.guid]
        -- Kill on Sight and Rivals already identify the mark in the list.
        local reason=tab==1 and saved and saved.reason
        local zone=e.zone or "—"
        if e.subzone and e.subzone~=zone then zone=zone.." • "..e.subzone end
        if e.x and e.y then zone=zone..fmt(" (%.1f, %.1f)",100*e.x,100*e.y) end
        rows[#rows+1]={name=e.name,guid=e.guid,identity="Level "..W.level(e).."   "..W.classLabel(e),
            color=W.color(e),zone=zone,when=v.stamp(e.at),
            result=e.result or "—",reason=saved and saved.reason,at=e.at,
            total=r and r.total,wins=r and r.wins,deaths=r and r.deaths,
            tip=(e.guild or e.spell or reason) and W.identity(e)
                ..(e.guild and "|n"..T.color(e.guild,"dim") or "")
                ..(e.spell and "|nKilling spell • "..T.color(e.spell,"timerGold") or "")
                ..(reason and "|n"..T.color(reason,"red") or "") or nil,
            encounters=function() go("world",{tab=1,guid=e.guid}) end,
            mark=function(reason) W.mark(d,e,reason); P.refresh(); P.render() end}
    end
    if tab==1 then
        local log=d.encounters or {}
        for i=#log,1,-1 do
            if not screen.guid or log[i].guid==screen.guid then add(log[i]) end
        end
    elseif tab==2 then
        for _,e in pairs(list) do add(e) end
        table.sort(rows,function(a,b) return a.at>b.at end)
    else
        for _,r in ipairs(W.rivals(d)) do add(r.last,r) end
    end
end

-- 100% preserves the original automatic fit. A smaller display can cap
-- the current size without overwriting the preference for a larger one.
local function dashboardScale()
    local fit=math.min((UIParent:GetWidth()-20)/P.studio.width,(UIParent:GetHeight()-20)/P.studio.height)
    local limit=math.max(100,math.min(200,math.floor(fit*100)))
    local percent=math.floor((tonumber(P.cfg.dashboardScale) or 1)*100+.5)
    return math.max(50,math.min(limit,percent)),limit,fit>0 and math.min(1,fit) or 1
end
function I.applyDashboardScale()
    local percent,_,base=dashboardScale()
    P.window:SetScale(base*(percent/100))
end
local function setDashboardScale(percent)
    P.cfg.dashboardScale=percent/100
    I.applyDashboardScale()
    P.refresh()
end

local groups={
    {title="Battle HUD",icon="BattleHUD"},{title="Battle Alerts",icon="BattleAlerts"},
    {title="Ping sounds",icon="Chat"},{title="Threat Tracker",icon="ThreatTracker"},
    {title="Tracking",icon="Players"},{title="Enemy alerts",icon="Battle"},
    {title="Equipment",icon="Gear"},{title="Tools",icon="Settings"},
}
local function options(v)
    local cfg,rows,i=P.cfg,{},v.group
    v.options,v.sections,v.master=rows,{},nil
    v.dashboardPercent,v.dashboardLimit=dashboardScale()
    v.setDashboardScale=setDashboardScale
    -- A switch before the first section controls the page's main feature.
    -- A section without a title uses its first switch as the heading.
    local current
    local function section(title,icon,column,hint,disabled)
        current={title=title,icon=icon,column=column,hint=hint,rows={},disabled=disabled}
        v.sections[#v.sections+1]=current
    end
    -- Change only this draw's controls. The stored choices survive disabling
    -- a parent, and every redraw reevaluates any nested dependencies.
    local function disable(row,reason)
        if reason and not row.disabled then
            row.disabled,row.change,row.play=reason,nil,nil
        end
    end
    local function add(label,detail,value,change,on,play)
        local row={label=label,detail=detail,value=value,on=on,play=play,
            change=change and function(button)
                change(button)
                if P.window:IsShown() then P.refresh() end
                P.render()
            end}
        rows[#rows+1]=row
        if current then disable(row,current.disabled or current.childrenDisabled) end
        if not current then v.master=row
        elseif not current.title and not current.control then current.control=row
        else current.rows[#current.rows+1]=row end
        return row
    end
    local function cycle(label,detail,value,change,disabled)
        local row=add(label,detail,value,change)
        row.cycle=true
        disable(row,disabled)
    end
    local function toggle(label,detail,on,change)
        return add(label,detail,on and "On" or "Off",change,not not on)
    end
    local function switch(key,label,detail,default)
        local on=cfg[key]
        if on==nil then on=default end
        toggle(label,detail,on,function()
            cfg[key]=not on
            if key=="itemIndicators" then P.itemIndicators.refresh() end
        end)
    end
    local panel=({1,2,nil,3})[i]
    local hudOff=cfg.hidden and "Turn on Battle HUD to use this setting."
    local alertOff=cfg.showAnnouncements==false and "Turn on Battle Alerts to use this setting."
    local trackerOff=cfg.nearby==false and "Turn on Threat Tracker to use this setting."
    local battleHudOff=hudOff or not L.enabled(1,"pvp") and "Turn on Battlegrounds in Battle HUD."
    local function areas(scope)
        local here=L.area()
        for _,area in ipairs(L.areas) do
            local id=area[1]
            if not scope or scope==(id=="pvp" and "battle" or "outside") then
                local detail=scope=="outside" and "Show the empty Battle Alerts header and mute button here."
                    or "Show "..groups[i].title.." in this area."
                toggle(area[2],detail,L.enabled(panel,id),function() L.toggleArea(cfg,panel,id) end).here=id==here
            end
        end
    end
    if panel then
        local enabled=({not cfg.hidden,cfg.showAnnouncements~=false,cfg.nearby~=false})[panel]
        local detail=panel==2 and "Pings, callout wheels and buff reminders work even when the feed is off."
            or panel==3 and "Show nearby enemies and alerts. Encounter logging works separately."
            or (enabled and "Show the main HUD in the selected areas. Turning it off keeps your choices."
                or "The HUD is hidden everywhere. Your area and map settings are saved.")
        toggle("Enable "..groups[i].title,detail,enabled,function()
            if panel==1 then cfg.hidden=enabled
            elseif panel==2 then cfg.showAnnouncements=not enabled
            else cfg.nearby=not enabled end
        end)
    end
    if i==1 then
        section("Area visibility","Maps","left","Choose where the HUD appears.",hudOff)
        areas()
        section(nil,"Ranks","right",cfg.showReputation and "Show standing and gains on selected maps." or "Turn on the bar to choose maps.",hudOff)
        switch("showReputation","Reputation bar","Show standing and gains. Locked rows move after combat.")
        current.childrenDisabled=not cfg.showReputation and "Turn on Reputation bar to use this setting."
        switch("hideExalted","Hide Exalted","Hide progress at maximum standing.",true)
        for _,entry in ipairs(v.maps) do
            local scene=entry.scene
            local on=cfg.reputationMaps[scene]~=false
            toggle(entry.name.." rep","Show the reputation bar on this map. Recording continues when hidden.",on,function() cfg.reputationMaps[scene]=not on end)
        end
        section("HUD view by battleground","BattleHUD","grid",nil,battleHudOff)
        for _,entry in ipairs(v.maps) do
            local mode=L.viewFor(entry.name)
            local pending=L.pendingView(P.d.live) and P.objectives.scene(P.d.live.map)==entry.scene
            cycle(entry.name,pending and "View changes after combat. Click to cycle again." or "Cycle the HUD view for this map.",
                L.views[mode],function(button)
                    local nextMode=L.nextView(L.viewFor(entry.name))
                    if button=="RightButton" then nextMode=L.nextView(nextMode) end
                    L.selectView(entry.name,nextMode)
                end)
        end
    elseif i==2 then
        section("Alert feed","BattleAlerts","left","Choose how battle reports appear.",alertOff)
        areas("battle")
        local battleAlertsOff=not L.enabled(2,"pvp") and "Turn on Battlegrounds in Battle Alerts."
        cycle("Alert duration","How long each battle alert stays visible.",P.objectives.alertDuration().."s",function(button)
            cfg.alertDuration=P.objectives.alertDuration(button=="RightButton" and -1 or 1)
        end,battleAlertsOff)
        cycle("Visible alerts","Show up to this many alerts, newest first.",tostring(P.objectives.alertRows()),function(button)
            cfg.alertRows=P.objectives.alertRows(button=="RightButton" and -1 or 1)
        end,battleAlertsOff)
        add("Alert placement","Move the alerts panel or attach it to a panel edge.","Edit",function() L.open(2) end)
        section("Callout wheel","Chat","left","Send objective calls from the HUD.",battleHudOff)
        switch("ringHover","Open wheel on hover","Hover for half a second, or instantly in combat.")
        switch("wheelMouseOnly","Mouse-only wheel","Keep 1–5 and C free while open. Changes apply outside combat.")
        local reminders=P.buffReminderEnabled()
        section(nil,"Clock","right",reminders and "Check only your own buffs before the gates open." or "Turn on reminders to choose a time.")
        switch("buffReminder","Missing buff reminder","On by default for priests, druids, mages and paladins.",reminders)
        local seconds=P.buffSeconds()
        cycle("Buff reminder time","Choose On entry or 5–30 seconds before the gates open.",seconds==0 and "On entry" or seconds.."s",function(button)
            cfg.buffSeconds=P.buffSeconds(button=="RightButton" and -1 or 1)
        end,not reminders and "Turn on Missing buff reminder to choose a time.")
        add("Preview buff reminder","Drag the move icon to reposition. No spells or chat.","Preview",P.previewBuffReminder)
        section(nil,"Field","right",cfg.alertHideEmpty and "Turn this off to show the header in other areas." or "Show the empty header in these areas.",alertOff)
        switch("alertHideEmpty","Hide when empty","Hide the panel until the next report.")
        current.childrenDisabled=cfg.alertHideEmpty and "Turn off Hide when empty to show the header here."
        areas("outside")
    elseif i==3 then
        toggle("Ping sound","Unmuting raises 0% volume to 100% and enables both sources if neither is on.",not P.announcementsMuted(),P.toggleAnnouncementAudio)
        local muted=not v.master.on and "Turn on Ping sound to use this setting."
        section("Ping sources","BattleAlerts",nil,nil,muted)
        switch("playerPing","Player calls","Ping for player reports.")
        switch("gamePing","Game objective updates","Ping for assaults, defenses and captures.")
        section("Sound and volume","Chat")
        cycle("Ping style","Choose a sound for player calls and game updates.",P.pingStyle(),function(button)
            P.pingStyle(button=="RightButton" and -1 or 1)
        end,muted)
        cycle("Ping volume","Adjust in steps of 25%. At 0%, Ping sound turns off.",(cfg.pingVolume or 100).."%",function(button)
            cfg.pingVolume=((cfg.pingVolume or 100)+(button=="RightButton" and -25 or 25))%125
        end,muted)
        local sample=add("Play ping","Preview at the current volume, even while muted.","Play",P.playPingSample)
        disable(sample,cfg.pingVolume==0 and "Turn on Ping sound to restore the volume.")
    elseif i==4 then
        section("Area visibility","Maps","left","Choose where the tracker appears.",trackerOff)
        areas()
        section("Enemy list","Players","right","Control the size and contents of the list.",trackerOff)
        cycle("Visible rows","Limit the number of nearby enemies.",tostring(cfg.worldRows or 8),function(button)
            cfg.worldRows=4+((cfg.worldRows or 8)-4+(button=="RightButton" and -2 or 2))%8
        end)
        switch("onlyKos","Kill on Sight only","Show marked opponents and any active stealth warnings.")
        switch("worldHideEmpty","Hide when empty","Hide until enemies are detected.")
    elseif i==5 or i==6 then
        for _,o in ipairs(W.settings(i==5 and "Tracking" or "Enemy alerts")) do
            if o.group and (not current or current.title~=o.group) then
                section(o.group,current and "Chat" or "ThreatTracker")
            end
            local on
            if o[4]=="On" or o[4]=="Off" then on=o[4]=="On" end
            local row=add(o[2],o[3],o[4],o[5],on,o[6] and function() W.play(o[6]) end)
            disable(row,o.disabled)
        end
    elseif i==7 then
        section("Rewards and wishlist","Gear")
        switch("showGain","Item upgrades","Compare equipped gear and prioritize upgrades in Ready to buy.",true)
        switch("showShort","Missing requirements","Show missing rank, reputation, honor and marks.",true)
        switch("remember","Remember filters","Save separate Rewards and Wishlist filters per character.",true)
        section("Bags and vendors","Marks")
        switch("itemIndicators","PvP item indicators","Show tooltips, stars and spec icons in bags and at vendors.",true)
    else
        local owner=P.d.displayName or P.key
        section("Match data","Ledger")
        add("Match export",P.phrase("Copy all matches for {1} as CSV.",owner),"Export",function() v.run("export") end)
        add("New session",P.phrase("Reset counters for {1} and keep match history.",owner),"Start",P.startSession)
        section("Troubleshooting","Settings")
        add("Diagnostics",#P.unavailable.." unavailable events. Copy recent performance data.","Report",v.diagnostics)
        add("Blocked actions","Copy recent WoW action warnings and activity.","Report",function() v.run("blocked") end)
        add("Threat diagnostics","Print nearby enemy detection details.","Print",W.diagnose)
        local test=add("Test battle alert","Simulate an incoming report.","Test",function() v.run("testalert") end)
        disable(test,alertOff or P.d.live and not L.visible(2) and "Turn on Battlegrounds in Battle Alerts.")
        section("Interface","Overview")
        add("Minimap icon","Return the helmet to its default position.","Reset",P.resetMinimap)
    end
end

-- Sort only the menu. Saved filters use the original class indices.
local classOrder,classLabels,classTokens={},{"All classes"},{"ALL"}
for i in ipairs(P.UI.classNames) do classOrder[i]=i end
table.sort(classOrder,function(a,b) return P.UI.classNames[a]<P.UI.classNames[b] end)
for i,index in ipairs(classOrder) do
    classLabels[i+1]=P.UI.classNames[index]
    classTokens[i+1]=P.UI.classes[index]
end

local function classFilter(catalog,g,filter)
    local current=P.UI.classIndex[catalog.selectedClass()]
    local selected,branches=1,{tokens=classTokens}
    for i,index in ipairs(classOrder) do
        branches[i+1]=catalog.logic.specs[classTokens[i+1]]
        if index==current then selected=i+1 end
    end
    -- A saved specialization belongs only to its class, even for shared names.
    for _,spec in ipairs(branches[selected] or {}) do
        if spec==g.spec then branches.selected=spec end
    end
    g.spec=branches.selected
    filter("Class & specialization",classLabels,selected,function(i,spec)
        g.classIndex,g.spec=classOrder[i-1] or 0,spec
    end,branches)
end

local function rankFilter(book,g,filter)
    local labels,chosen={"All ranks"},{}
    for rank in ipairs(book.ranks) do
        labels[rank+1]="Rank "..rank
        if g.ranks and g.ranks[rank] then chosen[#chosen+1]=rank end
    end
    local summary=#chosen==0 and labels[1] or #chosen==1 and labels[chosen[1]+1]
        or #chosen>5 and #chosen.." ranks selected" or "Ranks "..table.concat(chosen,", ")
    -- The open menu reads the current selection even across dashboard refreshes.
    local function checked(i)
        if i==1 then return not g.ranks end
        return g.ranks and g.ranks[i-1]
    end
    filter("Ranks",labels,{summary=summary,checked=checked,rank=#chosen==1 and chosen[1] or 0},function(i)
        if i==1 then g.ranks=nil; return end
        local ranks=g.ranks or {}
        ranks[i-1]=not ranks[i-1] or nil
        g.ranks=next(ranks) and ranks or nil
    end)
end

-- Compare the entire wishlist with the character's balances, regardless of active filters.
local function wishlistItems(v,book)
    local favorites,saved={},{}
    for _,id in ipairs(v.d.favorites or {}) do
        if book.byID[id] and not saved[id] then
            saved[id]=true
            favorites[#favorites+1]=book.byID[id]
        end
    end
    v.wishlistCount=#favorites
    v.wishlistTotals=P.rewards.favoriteTotals(v.d,favorites)
    return favorites,saved
end

local markLabels={Frost="AV",Pines="WSG",Basin="AB",Isles="DI"}
local function wishlistSummary(v,favorites,preview,gear)
    local catalog=I.catalog
    local totals=v.wishlistTotals
    local honor=P.UI.statText("honorGained",v.digits(totals.honor))
    local markCount=P.UI.statText("marks",totals.marks)
    v.favoriteCost=#favorites.." wishlisted   •   "..honor.." honor   •   "..markCount.." marks"
    if totals.money>0 then v.favoriteCost=v.favoriteCost.."   •   "..T.color(catalog.coins(totals.money),"gold") end
    if totals.unknown>0 then v.favoriteCost=v.favoriteCost.."   •   "..totals.unknown.." unpriced" end
    local gaps,costs,marks,unlocks={},{},{},{}
    local function need(title,label,n,balance,format,list,currencyTint)
        if n==0 then return end
        local gap=balance and math.max(0,n-balance)
        local status=not gap and "Balance unknown" or gap==0 and "Covered" or format(gap).." missing"
        local tint=not gap and "dim" or gap==0 and "mint" or "timerGold"
        costs[#costs+1]=T.field(title,format(n),currencyTint)
        costs[#costs+1]=T.color(status,tint)
        if not gap then list[#list+1]=(label~="" and label or title).." ?"
        elseif gap>0 then list[#list+1]=format(gap)..(label~="" and " "..label or "") end
        return gap
    end
    need("Honor","honor",totals.honor,v.honor,v.digits,gaps,"honorGained")
    need("Money","",totals.money,gear.money,catalog.coins,gaps)
    local missing,known=0,true
    for _,map in ipairs(v.maps) do
        local n=totals.byMark[map.id]
        if n then
            local gap=need(map.name.." marks",markLabels[map.scene],n,map.marks,v.digits,marks,"marks")
            if gap then missing=missing+gap else known=false end
        end
    end
    if #marks>0 then
        gaps[#gaps+1]=(known and v.digits(missing).." marks" or "Marks").." ("..table.concat(marks,", ")..")"
    end
    local rank,level,tiers,unknownLevel=0,0,{}
    for _,e in ipairs(favorites) do
        rank=math.max(rank,e.rank or 0)
        local required=catalog.logic.requiredLevel(e)
        if e.rank and required==nil then unknownLevel=true end
        level=math.max(level,required or 0)
        if e.tier and e.tier>=5 and e.tier<=8 then
            tiers[e.scene]=math.max(tiers[e.scene] or 0,e.tier)
        end
    end
    local function requirement(label,target,current,full)
        if target<=0 then return end
        local unknown=not current or current<0
        if unknown or current<target then
            unlocks[#unlocks+1]=label..(unknown and " ?" or "")
            costs[#costs+1]=T.color("Requires "..(full or label)..(unknown and " (current unknown)" or ""),"timerGold")
        end
    end
    requirement("Rank "..rank,rank,v.rank)
    requirement("Level "..level,level,gear.level)
    if unknownLevel then
        unlocks[#unlocks+1]="Level ?"
        costs[#costs+1]="Some item levels required to equip are unknown."
    end
    for _,map in ipairs(v.maps) do
        local tier=tiers[map.scene]
        if tier then
            local name=catalog.tierNames[tier]
            requirement(markLabels[map.scene].." "..name,tier,catalog.logic.rewardStanding(map.scene),map.name.." "..name)
        end
    end
    if totals.stale then costs[#costs+1]="Old vendor prices excluded. Visit the vendor to refresh." end
    if totals.unknown>0 then costs[#costs+1]=totals.unknown.." unpriced • known costs only" end
    if #gaps>0 then
        v.favoriteNeed="Still needed    "..table.concat(gaps,"   •   ")
        if #unlocks>0 then v.favoriteUnlocks="Unlocks needed    "..table.concat(unlocks,"   •   ") end
    elseif #unlocks>0 then
        v.favoriteNeed="Still needed    "..table.concat(unlocks,"   •   ")
    elseif #favorites==0 then v.favoriteNeed="Save gear to track the honor and marks you need."
    elseif totals.unknown>0 then v.favoriteNeed="Known costs covered • some prices unavailable"
    else v.favoriteNeed="No known shortfalls" end
    if #costs>0 then v.favoriteTip="Wishlist requirements|n"..table.concat(costs,"|n") end
    if #gaps>0 or #unlocks>0 then v.favoriteNeedColor="timerGold"
    elseif #favorites>0 and totals.unknown==0 then v.favoriteNeedColor="mint" end
    if preview then
        for _,label in ipairs(unlocks) do gaps[#gaps+1]=label end
        if #favorites==0 then
            v.favoriteCost="Your wishlist is empty"
            v.favoriteNeed="Save gear to track the honor and marks you need."
        elseif #gaps>0 then
            v.favoriteNeed="Still needed    "..gaps[1]..(#gaps>1 and "   +"..(#gaps-1).." more" or "")
        end
    end
end

local function gearView(v,preview)
    local g=preview or screen.gear or {scope="ranks"}
    if g.scope=="maps" and not g.scene then g.scene,g.tier=v.maps[1].scene,0 end
    if not preview then screen.gear=g end
    v.scope=g.scope
    local catalog=I.catalog
    local wishlist=g.scope=="favorites"
    local book=catalog.open(g,wishlist and "wishlistFilters" or "gearFilters")
    local G=catalog.logic
    local favorites,saved=wishlistItems(v,book)
    v.wishlistEmpty=wishlist and #favorites==0
    local currency={}
    for _,map in ipairs(v.maps) do currency[map.id]=map end
    v.filters={}
    local function filter(label,choices,selected,change,branches)
        v.filters[#v.filters+1]={label=label,options=choices,selected=selected,branches=branches,
            choose=function(i,spec) change(i,spec); redraw() end}
    end
    if g.scope=="maps" then
        v.rewardScene=g.scene
        v.selectRewardMap=function(entry)
            if entry.scene==g.scene then return end
            g.scene,g.tier=entry.scene,0
            redraw()
        end
    end
    classFilter(catalog,g,filter)
    if g.scope=="ranks" then rankFilter(book,g,filter) end
    filter("Slot",catalog.slots,g.slot or 1,function(i) g.slot=i end)
    if g.scope=="maps" then
        local tiers={0,5,6,7,8}
        if g.scene=="Frost" then tiers[6]=9 end
        local labels,tier={},1
        for i,n in ipairs(tiers) do
            labels[i]=catalog.tierNames[n]
            if n==g.tier then tier=i end
        end
        filter("Standing",labels,tier,function(i) g.tier=tiers[i] end)
    end
    filter("Affordable",{"Off","On"},g.afford and 2 or 1,function(i) g.afford=i==2 end)
    filter("Unlocked",{"Off","On"},g.unlocked and 2 or 1,function(i) g.unlocked=i==2 end)
    v.resetFilters=function()
        for _,key in ipairs(G.filterKeys) do g[key]=nil end
        g.tier=0
        resetControls()
        redraw()
    end
    local entries=catalog.entries(book,wishlist and favorites or nil)
    local result=G.filter(entries,g.scope=="ranks" and g.ranks)
    if wishlist or preview then wishlistSummary(v,favorites,preview,g) end
    v.items={}
    for _,e in ipairs(result) do
        local name=read(C_Item and C_Item.GetItemInfo or GetItemInfo,e.id)
        if not name then P.UI.requestItem(e.id); name="Item #"..e.id end
        local price,stale=P.rewards.cost(v.d,e)
        local amounts,marks,components={},{},{}
        local showShort=P.cfg.showShort~=false
        local missing
        local function addMark(part)
            if not part or (part.marks or 0)<=0 then return end
            local map=currency[part.mark]
            local gap=showShort and map and map.marks and part.marks-map.marks
            local mark={id=part.mark,count=part.marks}
            if gap and gap>0 then mark.short=gap end
            marks[#marks+1]=mark
        end
        if price then
            if (price.honor or 0)>0 then
                amounts[#amounts+1]=v.digits(price.honor).." honor"
                if showShort and v.honor and v.honor<price.honor then
                    missing="Missing "..v.digits(price.honor-v.honor).." honor"
                end
            end
            -- A combined price merges identical currencies. Different marks
            -- must be compared with their own balances, once per unowned part.
            if price.incomplete then
                if not price.baseOwned then addMark(price.base) end
                if not price.sealOwned then addMark(price.seal) end
            else addMark(price) end
            if (price.money or 0)>0 then amounts[#amounts+1]=catalog.coins(price.money) end
            if price.baseOwned and price.sealOwned then amounts[1]="Both owned" end
        end
        local cost=table.concat(amounts," + ")
        if cost=="" then cost=#marks>0 and "Marks only" or e.quest and "Quest reward" or "Price unknown" end
        if stale then cost=price and cost.." (reference)" or "Recheck vendor" end
        local req=catalog.requirement(e)
        if e.base and e.seal and price then components={e.base.id,e.seal[1]} end
        local owned=not v.offline and read(C_Item and C_Item.GetItemCount or GetItemCount,e.id,true,false,false,false)
        local gain=P.cfg.showGain~=false and G.gain(e)
        v.items[#v.items+1]={id=e.id,name=name,slot=G.slotLabel(e.id),requirement=req,
            price=cost,hasCurrencyCost=price and ((price.honor or 0)>0 or (price.money or 0)>0),
            marks=marks,partsOwned=price and price.baseOwned and price.sealOwned,
            owned=owned and owned>0 or false,gain=gain and "+"..gain.." ilvl" or nil,upgrade=gain,short=missing,saved=not not saved[e.id],
            components=components,favorite=function() catalog.favorite(e.id) end}
    end
end

-- A current battle takes priority over an outstanding invite. Keep the
-- post-match report available for the same interval as the result HUD.
function I.activity()
    if P.d.live then return "live",P.d.live end
    if P.summary then return "result",P.summary end
    local queues=P.queues or {}
    for _,q in ipairs(queues) do if q.ready then return "queue",q end end
    if queues[1] then return "queue",queues[1] end
    return L.area()=="city" and "city" or "field"
end

local function context(v)
    local kind,entry
    if v.offline then kind="field" else kind,entry=I.activity() end
    local ctx={kind=kind,title=entry and entry.map,queues=not v.offline and P.queues or {}}
    v.context=ctx
    if ctx.title then
        local scene=P.objectives.scene(ctx.title)
        for _,e in ipairs(v.maps) do if e.scene==scene then ctx.map=e; break end end
    end
    if kind=="field" and screen.page=="home" then
        ctx.session=v.session and v.session.n>0
        ctx.recent=ctx.session and v.session or A.recent(v.s)
        ctx.highlights=records(v,ctx.recent)
    elseif kind=="queue" then ctx.queue=entry
    elseif kind=="result" then ctx.battle=entry
    elseif kind=="live" and screen.page=="home" then
        ctx.battle=entry
        ctx.composition=I.teamSummary(entry)
        ctx.events=timeline(v,entry,6)
        ctx.stats,ctx.honor,ctx.rp=I.battleStats(entry)
        -- Use the HUD's objective model. Dashboard views never receive
        -- protected report/callout binders, which belong to the HUD only.
        local h={mode="Objectives"}
        P.objectives.describe(nil,entry,h)
        ctx.scores,ctx.nodes,ctx.estimate=h.scores,h.nodes,h.estimate
        for _,node in ipairs(ctx.nodes) do node.bind=nil end
    end
    if kind=="city" and screen.page=="home" then
        gearView(v,{scope="ranks",tier=0,transient=true,afford=true,unlocked=true})
        -- Sort only the temporary capital preview. Saved filters and catalog order stay intact.
        for i,item in ipairs(v.items) do item.order=i end
        table.sort(v.items,function(a,b)
            local x,y=a.upgrade or 0,b.upgrade or 0
            if x~=y then return x>y end
            return a.order<b.order
        end)
    end
end

function I.characterChanged()
    local current=screen.page
    I.reset()
    route(current=="match" and "history" or current=="characters" and "home" or current)
    P.refresh()
end
function I.draw(f,v)
    local D=P.studio
    wheel,searchVisible=nil,false
    -- Keep view-specific choices on the back stack for this session.
    screen.view=screen.view or {}
    v.view=screen.view
    v.page,v.query=screen.page,screen.query or ""
    v.go=function(page,focusSearch)
        go(page)
        if (page=="find" or focusSearch) and W.search:IsShown() then W.search:SetFocus() end
    end
    v.openQuests=function(button)
        if not v.linkQuest(v.currentQuest,button) then v.go("quests") end
    end
    v.close=function() f:Hide() end
    v.back,v.refresh,v.slice,v.search=back,P.refresh,slice,search
    v.resetPages=redraw
    v.edit=function(panel) L.open(panel or 1) end
    v.groups,v.group=groups,screen.group or 1
    v.settings=function(i) go("settings",{group=i}) end
    v.worldTabs={"Encounters","Kill on Sight","Rivals"}
    v.world=function(i) go("world",{tab=i}) end
    maps(v)
    context(v)
    if screen.page=="match" then match(v)
    elseif screen.page=="gear" then gearView(v)
    elseif screen.page=="world" then world(v)
    elseif screen.page=="settings" then options(v) end
    if not v.wishlistTotals and v.d.favorites and #v.d.favorites>0 then
        wishlistItems(v,I.catalog.open())
    end
    v.matchCount=#v.d.matches
    v.d=nil
    v.w,v.h=D.width,D.height
    f.ui:begin()
    D.draw(f.ui,v)
    f.ui:finish()
    if not searchVisible then W.search:Hide() end
    I.activityKind=v.context and not v.offline and v.context.kind or nil
    if I.activityKind=="live" and screen.page=="home" then
        I.liveRows,I.liveDeaths,I.liveHonor,I.liveRP=P.teamRows,P.d.live.observedDeaths,P.earned,P.earnedRP
        I.liveObjective=P.currentObjective
        local current=v.context.nodes[I.liveObjective]
        I.liveObjectiveTint=current and current.locationTint
    else I.liveRows=nil end
    I.revision,I.worldRevision=A.detailRevision,W.revision
end
function I.changed()
    if I.activityKind and (screen.page=="home" or screen.page=="maps") then
        local kind,entry=I.activity()
        -- A batched score or currency event can arrive in the same second as the clock tick.
        if kind=="live" and screen.page=="home" and (I.liveRows~=P.teamRows or I.liveObjective~=P.currentObjective or
            I.liveObjectiveTint~=P.objectives.locationTint(entry,P.currentObjective) or
            I.liveDeaths~=entry.observedDeaths or I.liveHonor~=P.earned or I.liveRP~=P.earnedRP) then return true end
        if kind~=I.activityKind or ((kind=="live" or kind=="queue") and time()>P.last) then return true end
    end
    return time()-P.last>=4 or I.revision~=A.detailRevision or screen.page=="world" and I.worldRevision~=W.revision
end
