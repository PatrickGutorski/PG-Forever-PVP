local _,P=...
local UI,O,U=P.UI,P.objectives,P.studio.ui
local T={}
P.tutorial=T

-- Rebuild the scene at each checkpoint so /reload never depends on a
-- transient wheel, previous click, or a timer that might have expired.
local steps={
    {view=1,target="view",title="Switch to Score view",
        why="Small view shows the clock and honor.\nScore adds both teams' points and bases.",
        action="Click + in the Battle HUD header."},
    {view=4,target="estimate",title="Share the forecast",
        why="The estimate assumes bases stay held\nand current captures finish uncontested.",
        action="Click the Estimate row to report\nthe predicted result and time left."},
    {view=4,target="view",title="Find the objectives",
        why="Objectives view adds a row for each\nbase, with capture timers and callouts.",
        action="Click + again to show Objectives."},
    {view=2,target="timer",title="Share a capture timer",
        why="The Horde is taking Lumber Mill. The\ngold timer shows how long you have.",
        action="Click the chat bubble beside the\nLumber Mill timer."},
    {view=2,target="Stables",choice=3,title="Call for help",
        why="Three enemies are heading for Stables.\nWarn your team with the callout wheel.",
        action="Left-click Stables, then press 3\nor click 3 at the top of the wheel.",
        mouse="Left-click Stables, then click 3\nat the top of the wheel."},
    {view=2,target="Stables",choice=6,requiredKey="C",title="Give the all clear",
        why="Stables is safe again. Clear replaces\nthe incoming warning in Battle Alerts.",
        action="Left-click Stables again, then press C\non your keyboard to call Clear."},
    {target="mute",title="Battle Alerts",panel="Battle Alerts",
        why="The newest call appears at the top.\nMuting pings keeps all calls visible.",
        action="Click the bell beside Battle Alerts\nto mute pings.",
        after="The red X means pings are muted.\nClick the bell again to restore them."},
    {view=2,target="teams",title="Team composition",
        why="Compare team sizes, average PvP ranks\nand class counts for both factions.",
        action="Click the crossed swords in the top\nright corner of the Battle HUD.",
        after="Compare the two teams, then click\nthe X with the red border."},
    {target="threat",title="Threat Tracker",panel="Threat Tracker",
        why="The tracker shows nearby enemies.\nLook for the row marked Targets you.",
        action="Left-click Bloodrage to select\nthe warrior targeting you.",
        after="Outside combat, click your target\nagain to send an information ping."},
    {target="minimap",title="Minimap controls",panel="Minimap",
        why="The helmet on the minimap controls\nyour dashboard and the whole HUD.",
        action="Left-click the helmet to open\nthe Forever PvP dashboard.",
        after="Right-click the helmet to hide\nthe dashboard and all HUD panels.",
        restore="Right-click the dimmed helmet again\nto bring everything back."},
    {target="buffs",title="Request missing buffs",panel="Buff reminder",
        why="Before the gates open, the numbers\nshow how many players need each buff.",
        action="Left-click Post missing buffs to\nask your team in instance chat.",
        after="Watch the bars fill as your team\napplies the missing buffs."},
}
local complete={panel="Buff reminder",title="Ready for battle",
    why="Everyone is buffed. The button is now\ndisabled, so you can’t post again."}
local width,height=766,450
local index,unlock,followUp,returnToWindow
local draw
local function close()
    if not T.active or (unlock and index~=#steps+1) then return end
    T.active=false
    T.frame:Hide()
    if unlock then
        P.db.tutorialStep=nil
        unlock()
        unlock=nil
    elseif returnToWindow and not P.uiHidden and not P.layout.draft then
        P.window:Show()
        P.refresh()
    end
end
-- Show feedback in place of the right-hand heading, above the practice HUD.
-- Leave room for the replay close button and keep the instructions visible.
local function animatePreview(f,elapsed)
    f.age=f.age+elapsed
    if f.age>=5 then
        f:Hide()
        T.heading:Show()
        return
    end
    local entry=math.min(1,f.age/.2)
    if f.age-elapsed<.2 then f:SetPoint("TOPLEFT",374-12*(1-entry)^2,-4) end
    f:SetAlpha(math.min(entry,(5-f.age)/.4,1))
    f.progress:SetWidth(math.max(1,312*(1-f.age/5)))
end
local function preview(message,ping)
    local f=T.preview
    local c=f.ui
    c:begin()
    c:card(0,0,336,54,"paper")
    c:icon(ping and "ThreatTracker" or "Chat",12,4,12,"gold")
    c:label(30,1,294,17,ping and "Practice ping" or "Instance chat preview",13,"gold")
    local first,last=message:match("^(.-) %- (%d+:%d+ remaining)$")
    if first then
        U.fit(c,12,18,312,15,first,14,"text")
        U.fit(c,12,33,312,15,last,14,"text")
    else U.fit(c,12,18,312,30,message,16,"text") end
    f.progress=c:rect(12,50,312,2,"gold")
    c:finish()
    T.heading:Hide()
    f.age=0
    animatePreview(f,0)
    f:Show()
end
local function animatePing(f,elapsed)
    f.age=f.age+elapsed
    if f.age>=8 then f:Hide(); return end
    local phase=f.age<2.4 and f.age/.8%1 or 1
    local size=20+30*phase
    f.pulse:SetSize(size,size)
    f.pulse:SetAlpha(.7*(1-phase))
    f:SetAlpha(math.min(1,(8-f.age)/.4))
end
local function showPing()
    local f=T.ping
    f.age=0
    animatePing(f,0)
    f:Show()
end
local function advance(message)
    local ping=steps[index].target=="threat"
    followUp=false
    index=index+1
    if unlock then P.db.tutorialStep=index end
    if index<=#steps then T.preview:Hide() end
    draw()
    if ping then showPing() end
    if message then preview(message,ping) end
end
local function choose(i,key)
    local step=steps[index]
    if not T.active or not step or not step.choice or not T.wheel.menu:IsShown() then return end
    if i==step.choice and step.requiredKey and key~=step.requiredKey then
        -- Keep the wheel open so a mouse click can be corrected immediately.
        T.wheel.detail:SetText("Press "..step.requiredKey)
        return
    end
    T.wheel.menu:Hide()
    if i==step.choice then advance(T.wheel.message)
    else draw(i~=7) end
end

-- A required key applies only to its practice wheel, even in mouse-only
-- replays. Leave the live bindings and saved preference untouched.
local wheelKeys={"1","2","3","4","5","C"}
local function keyboardEnabled(step)
    return step.requiredKey~=nil or not P.cfg.wheelMouseOnly and type(T.wheel.menu.SetPropagateKeyboardInput)=="function"
end
local function wheelKey(menu,key)
    if not T.active or not menu:IsShown() or not T.frame:IsShown() or P.read(InCombatLockdown) then return end
    local step=steps[index]
    local choice
    if step and keyboardEnabled(step) and not P.read(IsModifierKeyDown) and not P.read(GetCurrentKeyBoardFocus) then
        if step.requiredKey then
            if key==step.requiredKey then choice=step.choice end
        else
            for i,k in ipairs(wheelKeys) do
                if key==k then choice=i; break end
            end
        end
    end
    if menu.SetPropagateKeyboardInput then menu:SetPropagateKeyboardInput(not choice) end
    if choice then choose(choice,key) end
end

-- Anchor a single border to the active button, including wheel choices
-- and the scaled team window. It never intercepts the player's clicks.
local function makeOutline()
    local f=CreateFrame("Frame",nil,T.frame)
    f:SetFrameLevel(T.frame:GetFrameLevel()+12)
    for _,edge in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
        local t=f:CreateTexture(nil,"OVERLAY")
        t:SetColorTexture(1,.14,.15,1)
        if edge=="TOP" or edge=="BOTTOM" then
            t:SetHeight(3)
            t:SetPoint(edge.."LEFT")
            t:SetPoint(edge.."RIGHT")
        else
            t:SetWidth(3)
            t:SetPoint("TOP"..edge)
            t:SetPoint("BOTTOM"..edge)
        end
    end
    return f
end
local function highlight(button)
    T.outline:Show()
    T.outline:ClearAllPoints()
    T.outline:SetPoint("TOPLEFT",button,"TOPLEFT",-2,2)
    T.outline:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",2,-2)
end

-- Buttons can move out from under the pointer during a click. Restore the
-- ordinary pointer without cancelling a carried item or a targeting spell.
local function restorePointer()
    if not P.read(GetCursorInfo) and not P.read(SpellIsTargeting) then P.read(ResetCursor) end
end

-- Read-only canvases ignore all live actions. Only the requested control
-- gets a plain mouse button, positioned by the production renderer.
local function practice(c,key,x,y,w,h,message)
    local step=steps[index]
    if not step or step.target~=key then return end
    highlight(UI.hit(c,x,y,w,h,function(button)
        if button~="LeftButton" or not T.active or steps[index]~=step then return end
        if step.choice then
            local menu=T.wheel.menu
            T.wheel.message=message
            menu:ClearAllPoints()
            menu:SetPoint("CENTER",c.frame,"TOPLEFT",x+w/2,-y-h/2)
            local keys=keyboardEnabled(step)
            menu:EnableKeyboard(keys)
            if keys and menu.SetPropagateKeyboardInput then menu:SetPropagateKeyboardInput(true) end
            T.wheel.detail:SetText("")
            T.wheel.choices[6].shortcut:SetText(keys and "C" or "")
            menu:Show()
            highlight(step.requiredKey and T.keycap or T.wheel.choices[step.choice])
        elseif step.after and not followUp then
            followUp=true
            draw()
        else advance(message) end
        restorePointer()
    end))
end
local function samplePanel(w,h)
    local f=CreateFrame("Frame",nil,T.frame)
    local scale=h and math.min(1,(height-74)/h) or 1
    f:EnableMouse(true)
    f:SetScale(scale)
    f:SetPoint("TOP",T.frame,"TOP",175/scale,-62/scale)
    f:SetSize(w,h or 1)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(UI.rgb("bg"))
    local c=UI.canvas(f,true)
    c.panelWidth,c.readOnly,c.practice,c.hit=w,true,practice,function() end
    f.ui=c
    return f
end
local function showTeams()
    local rows={}
    local function side(id,counts)
        for j,count in ipairs(counts) do
            for i=1,count do
                rows[#rows+1]={side=id,class=UI.classes[j],rank=4+(j+i+id)%10}
            end
        end
    end
    side(1,{3,2,2,1,2,1,1,3,0})
    side(0,{2,1,3,3,2,1,1,0,2})
    local v=P.interface.teamCounts(rows)
    v.map,v.scene,v.compact="Arathi Basin","Basin",true
    v.w,v.h=P.studio.compactWidth,P.studio.compactHeight
    v.close=advance
    local c=T.teams.ui
    c.hit=function(self,x,y,w,h,fn)
        if fn==v.close then practice(self,"teams",x,y,w,h) end
    end
    c:begin()
    P.studio.teams(c,v)
    c:finish()
    T.teams:Show()
end
local function animateTarget(f,elapsed)
    f.age=f.age+elapsed
    local entry=math.min(1,f.age/.25)
    f:SetPoint("TOPLEFT",374,-f.anchorY-10*(1-entry)^2)
    f:SetAlpha(entry)
    if entry==1 then f:SetScript("OnUpdate",nil) end
end
local function showTarget(enemy,top)
    local f=T.target
    local c=f.ui
    c:begin()
    c:card(0,0,368,78,"bg")
    c:icon("ThreatTracker",17,23,32,"mint")
    c:label(66,8,135,20,"Your target",13,"mint")
    c:label(201,8,151,20,"Level "..enemy.level.." "..P.world.classLabel(enemy),13,"sub","RIGHT")
    c:label(66,28,230,25,enemy.name,18,P.world.color(enemy))
    c:label(296,28,56,25,"100%",13,"text","RIGHT")
    c:bar(66,58,286,6,1,"red")
    c:finish()
    f.anchorY,f.age=top,0
    animateTarget(f,0)
    f:SetScript("OnUpdate",animateTarget)
    f:Show()
end
-- Keep a practice minimap on screen even when all sample panels disappear.
-- Only this button is interactive. Never toggle the player's live UI.
local function minimapClick(_,button)
    local step=steps[index]
    if not T.active or not step or step.target~="minimap" then return end
    if not followUp and button=="LeftButton" then
        followUp="dashboard"
    elseif followUp=="dashboard" and button=="RightButton" then
        followUp="hidden"
        T.preview:Hide()
        T.ping:Hide()
    elseif followUp=="hidden" and button=="RightButton" then
        advance()
        restorePointer()
        return
    else return end
    draw()
    restorePointer()
end
local function makeMinimap()
    local map=CreateFrame("Frame",nil,T.frame)
    map:SetPoint("TOPLEFT",612,-294)
    map:SetSize(128,128)
    local c=UI.canvas(map)
    c:art("WheelDisc",0,0,128,128,"gold",-5)
    c:art("WheelDisc",2,2,124,124,"dark",-4)
    c:art("WheelDisc",6,6,116,116,"264439",-3)
    c:label(54,7,20,18,"N",12,"gold","CENTER")
    c:icon("Stable",30,31,16,"blue")
    c:icon("Mill",84,40,16,"gold")
    c:icon("Farm",72,83,16,"red")
    c:icon("Play",57,57,14,"white"):SetRotation(math.pi/2)
    local icon=P.interface.makeMinimapButton(map)
    icon:SetPoint("CENTER",map,"CENTER",-45,-45)
    icon:SetScript("OnClick",minimapClick)
    icon:Show()
    T.minimap,T.helmet=map,icon

    local dashboard=CreateFrame("Frame",nil,T.frame)
    dashboard:SetSize(220,128)
    dashboard:SetPoint("TOPLEFT",374,-294)
    c=UI.canvas(dashboard)
    dashboard.ui=c
    c:card(0,0,220,128,"bg",-8)
    c:icon("BattleHUD",14,12,16,"gold")
    U.fit(c,38,8,172,24,"Forever PvP dashboard",14,"text")
    U.landscape(c,{scene="Basin"},8,38,204,82,6,"bg")
    c:label(18,42,182,20,"NOW",11,"mint")
    c:label(18,62,182,25,"Arathi Basin",16,"text")
    c:icon("Honor",18,94,14,"gold")
    c:label(40,90,142,22,"380 honor",13,"gold")
    T.dashboard=dashboard
end
-- A five-player group receives one buff at a time. Never inspect real
-- auras, arm a secure action or change the player's reminder preference.
local function showBuffs(applied)
    local fortitude=math.min(5,3+applied)
    local mark=applied==3 and 5 or 4
    local c=T.hud.ui
    c:begin()
    local y=c:panelHeader(0,c.panelWidth,"Players","Group buffs","")
    local function row(name,count)
        local tint=count==5 and "mint" or "gold"
        c:label(14,y,220,24,name,14,"text")
        c:label(234,y,120,24,count.." / 5 buffed",13,tint,"RIGHT")
        c:bar(14,y+26,340,5,count/5,tint)
        y=y+44
    end
    row("Fortitude",fortitude)
    row("Mark of the Wild",mark)
    T.hud:SetSize(c.panelWidth,y)
    c:finish()
    T.hud:Show()
    local b=T.buffButton
    O.setBuffStatus(b,P.buffRequest(5-fortitude,5-mark,0,0))
    b:Show()
end
local function applyBuffs(b,elapsed)
    b.age=b.age+elapsed
    local applied=math.floor(b.age/.8)
    if applied>=3 then
        b:SetScript("OnUpdate",nil)
        advance()
    elseif applied~=b.applied then
        b.applied=applied
        showBuffs(applied)
    end
end
local function postBuffs(b,button)
    local step=steps[index]
    if not T.active or not step or step.target~="buffs" or followUp or button~="LeftButton" then return end
    followUp=true
    b.age,b.applied=0,0
    draw()
    preview(b.summary:GetText())
    b:SetScript("OnUpdate",applyBuffs)
    restorePointer()
end
local function scene(step)
    local teams=step.target=="teams" and followUp
    if teams or step.target=="mute" then T.hud:Hide() end
    if step.target~="mute" then T.alerts:Hide() end
    if teams then return showTeams() end
    T.teams:Hide()
    local hud=T.hud.ui
    hud.practiceChoice=step.choice
    if step.target=="buffs" or step==complete then
        T.minimap:Show()
        T.helmet:SetAlpha(1)
        T.dashboard:Show()
        showBuffs(step==complete and 3 or 0)
        if step~=complete then
            if followUp then T.outline:Hide() else highlight(T.buffButton) end
        end
        return
    end
    local minimap=step.target=="minimap"
    if minimap then
        T.minimap:Show()
        T.helmet:SetAlpha(followUp=="hidden" and .65 or 1)
        highlight(T.helmet)
        if followUp=="hidden" then
            T.hud:Hide()
            T.target:Hide()
            T.dashboard:Hide()
            return
        end
        if followUp=="dashboard" then T.dashboard:Show() end
    end
    if step.target=="threat" or minimap then
        local selected=minimap or followUp
        hud:begin()
        local h,enemy,x,y=P.world.drawPractice(hud,selected)
        T.hud:SetSize(hud.panelWidth,h)
        hud:finish()
        T.hud:Show()
        if selected and not T.target:IsShown() then showTarget(enemy,62+h+16) end
        T.ping:SetPoint("CENTER",T.hud,"TOPLEFT",x,-y)
        return
    end
    local m={map="Arathi Basin",duration=812,bars="1240 / 980",honorGained=380,layout={},events={}}
    O.preview(m)
    if step.target=="mute" then
        -- Only this lesson shows the feed. Keep the same calls visible
        -- while the player switches the sample bell off and back on.
        O.report(m,"ST clear",nil,3,"test")
        O.report(m,"LM 2 incoming",nil,1,"test")
        O.report(m,"BS help",nil,0,"test")
        local alerts=T.alerts.ui
        alerts.practiceMuted=followUp
        alerts:begin()
        T.alerts:SetSize(alerts.panelWidth,O.drawAnnouncements(alerts,m))
        alerts:finish()
        T.alerts:Show()
        return
    end
    hud:begin()
    T.hud:SetSize(hud.panelWidth,P.drawHUD(hud,m,step.view,m.layout))
    hud:finish()
    T.hud:Show()
end
local function lines(c,y,text,size,tint)
    for line in text:gmatch("[^\n]+") do
        U.fit(c,26,y,304,21,line,size,tint)
        y=y+21
    end
end
-- Keep the card aligned with the progress bar and center the entire
-- prompt, including the accent, whether it takes one or two lines.
local function instruction(c,text)
    local x,y,w,h=24,190,302,64
    local lineHeight=20
    local _,breaks=text:gsub("\n","")
    local contentHeight=(breaks+1)*lineHeight
    local top=y+(h-contentHeight)/2
    c:card(x,y,w,h,"raised")
    c:rect(x+10,top,3,contentHeight,"mint",1)
    for line in text:gmatch("[^\n]+") do
        U.fit(c,x+22,top,w-34,lineHeight,line,15,"mint")
        top=top+lineHeight
    end
end
local function shortcuts(c,step)
    if step.requiredKey then
        T.keycap=c:card(26,299,48,42,"gold")
        c:label(26,299,48,42,step.requiredKey,21,"dark","CENTER")
        U.fit(c,88,298,238,22,"Keyboard required",15,"text")
        U.fit(c,88,320,238,22,"Press C while the wheel is open.",13,"sub")
        return
    end
    if P.cfg.wheelMouseOnly then
        lines(c,296,"Mouse-only wheel is on. Turn it off in\nBattle Alerts to use 1–5 and C.",13,"sub")
        return
    end
    local title=keyboardEnabled(step) and "Keyboard shortcuts while the wheel is open" or "Keyboard shortcuts for the live wheel"
    U.fit(c,26,280,300,20,title,13,"sub")
    for i,key in ipairs(wheelKeys) do
        local x=26+(i-1)*51
        local selected=step.choice==i
        c:card(x,305,44,28,selected and "gold" or "track")
        c:label(x,305,44,28,key,15,selected and "dark" or "text","CENTER")
    end
    lines(c,338,"1–5 for enemy counts   •   C for Clear",13,"sub")
end
draw=function(retry)
    local step=steps[index] or complete
    local c=T.frame.ui
    c:begin()
    c:card(0,0,width,height,"bg",-8)
    U.cover(c,{scene="Basin"},350,0,width-350,height,nil,nil,-7)
    c:rect(350,0,width-350,height,"dark",-6,.72)
    c:icon("BattleHUD",24,20,22,"gold")
    c:label(54,18,174,26,"Forever PvP",17,"text")
    U.right(c,228,18,98,26,step==complete and "Complete" or ("Step "..index.." / "..#steps),13,"mint")
    local spacing=308/#steps
    for i=1,#steps do
        c:rect(25+(i-1)*spacing,58,spacing-6,4,i<index and "mint" or i==index and "gold" or "track")
    end
    U.fit(c,26,82,302,32,step.title,21,"text")
    lines(c,123,step.why,14,"sub")
    if step==complete then
        highlight(U.button(c,26,206,298,unlock and "Unlock Forever PvP" or "Finish practice",close,true,nil,42))
    else
        local action=followUp=="hidden" and step.restore or followUp and step.after or step.action
        if step.choice then
            if not keyboardEnabled(step) then action=step.mouse end
            shortcuts(c,step)
        end
        instruction(c,action)
    end
    if step.target=="buffs" then
        lines(c,287,"Enable Announce missing buffs in\nSettings → Battle Alerts.",13,"sub")
    elseif step==complete then
        lines(c,287,"Use /fpvp to open the dashboard or\n/fpvp edit to arrange your panels.",13,"sub")
    end
    if followUp=="hidden" then
        c:label(374,180,368,32,"HUD hidden",19,"text","CENTER")
        c:label(374,212,368,24,"The minimap button stays visible.",14,"sub","CENTER")
    end
    if retry then lines(c,257,"Try again. Open the Stables wheel.",13,"gold") end
    U.rule(c,24,370,302)
    local hint=unlock and "Finish all steps to unlock the addon." or "Replay practice with /fpvp tutorial."
    if index==1 then hint="Follow the red border to get started." end
    lines(c,384,hint.."\nPractice calls never go to chat.",13,"dim")
    T.heading=c:label(374,18,282,26,(step.panel or "Battle HUD").." practice",16,"text")
    if T.preview:IsShown() then T.heading:Hide() end
    if not unlock then
        U.icon(c,718,16,"Close",close,"Close practice")
    end
    c:finish()
    scene(step)
end

function T.focus()
    local f=T.frame
    f:ClearAllPoints()
    f:SetPoint("CENTER")
    f:SetScale(math.min(1,(UIParent:GetWidth()-20)/width,(UIParent:GetHeight()-20)/height))
    if P.read(InCombatLockdown) then
        f:Hide()
        print("Forever PvP • HUD practice will resume after combat.")
    else
        f:Show()
        f:Raise()
    end
end
local function setup()
    local f=CreateFrame("Frame","ForeverPvPTutorial",UIParent)
    T.frame=f
    f:SetFrameStrata("DIALOG")
    f:SetSize(width,height)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    local title=CreateFrame("Frame",nil,f)
    title:SetPoint("TOPLEFT")
    title:SetSize(350,54)
    title:EnableMouse(true)
    title:RegisterForDrag("LeftButton")
    title:SetScript("OnDragStart",function() f:StartMoving() end)
    title:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    f.ui=UI.canvas(f)
    T.preview=CreateFrame("Frame",nil,f)
    T.preview:SetSize(336,54)
    T.preview.ui=UI.canvas(T.preview)
    T.preview:SetScript("OnUpdate",animatePreview)
    T.hud=samplePanel(368)
    T.target=CreateFrame("Frame",nil,f)
    T.target:SetSize(368,78)
    T.target.ui=UI.canvas(T.target)
    local ping=CreateFrame("Frame",nil,T.hud)
    T.ping=ping
    ping:SetSize(20,20)
    ping:EnableMouse(false)
    local c=UI.canvas(ping)
    ping.pulse=c:art("Disc",0,0,20,20,"gold",-2)
    ping.pulse:ClearAllPoints()
    ping.pulse:SetPoint("CENTER")
    local atlas="Ping_Marker_Icon_NonThreat"
    if P.read(C_Texture and C_Texture.GetAtlasInfo,atlas) then
        c:art("Chat",0,0,20,20,"white"):SetAtlas(atlas,false)
    else
        c:art("Disc",0,0,20,20,"gold")
        c:label(0,0,20,20,"!",16,"dark","CENTER")
    end
    ping:SetScript("OnUpdate",animatePing)
    T.alerts=samplePanel(368)
    T.teams=samplePanel(P.studio.compactWidth,P.studio.compactHeight)
    makeMinimap()
    local buff=CreateFrame("Button",nil,f)
    T.buffButton=buff
    O.drawBuffButton(buff,368)
    UI.highlight(buff)
    buff:SetPoint("TOPLEFT",374,-206)
    buff:RegisterForClicks("LeftButtonUp")
    buff:SetScript("OnClick",postBuffs)
    T.outline=makeOutline()
    T.wheel=O.practiceWheel(T.hud)
    T.wheel.title:SetText("ST")
    T.wheel.menu:SetScript("OnKeyDown",wheelKey)
    for i,b in ipairs(T.wheel.choices) do
        b:RegisterForClicks("LeftButtonUp")
        b:SetScript("OnClick",function() choose(i); restorePointer() end)
    end
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:SetScript("OnEvent",function(self,event)
        if not T.active then return end
        if event=="PLAYER_REGEN_DISABLED" then
            self:StopMovingOrSizing()
            self:Hide()
        else T.focus() end
    end)
end
function T.start(startAddon)
    if not T.frame then setup() end
    returnToWindow=not startAddon and P.window:IsShown()
    if returnToWindow then P.window:Hide() end
    T.active,unlock,followUp=true,startAddon,false
    index=P.db.tutorialStep or 1
    if not steps[index] and index~=#steps+1 then index=1 end
    T.wheel.menu:Hide()
    T.preview:Hide()
    T.target:Hide()
    T.ping:Hide()
    T.minimap:Hide()
    T.dashboard:Hide()
    T.buffButton:SetScript("OnUpdate",nil)
    T.buffButton:Hide()
    draw()
    T.focus()
end
