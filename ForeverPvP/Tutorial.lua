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
    {view=2,target="Stables",choice=6,title="Give the all clear",
        why="Stables is safe again. Clear replaces\nthe incoming warning in Battle Alerts.",
        action="Left-click Stables again, then press C\nor click Clear on the wheel.",
        mouse="Left-click Stables again, then click\nClear at the bottom of the wheel."},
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
}
local complete={view=2,title="Ready for battle",
    why="Open the journal with the minimap\nhelmet or /fpvp. Use /fpvp edit to\narrange your HUD outside combat."}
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
-- A local preview replaces the footer briefly, leaving the next prompt
-- and all wheel shortcuts visible. Reuse the same frame for rapid calls.
local function animatePreview(f,elapsed)
    f.age=f.age+elapsed
    if f.age>=5 then
        f:Hide()
        T.footer:Show()
        return
    end
    local entry=math.min(1,f.age/.2)
    if f.age-elapsed<.2 then f:SetPoint("TOPLEFT",24-12*(1-entry)^2,-376) end
    f:SetAlpha(math.min(entry,(5-f.age)/.4,1))
    f.progress:SetWidth(math.max(1,278*(1-f.age/5)))
end
local function preview(message,ping)
    local f=T.preview
    local c=f.ui
    c:begin()
    c:card(0,0,302,68,"paper")
    c:icon(ping and "ThreatTracker" or "Chat",12,5,14,"gold")
    c:label(34,2,256,20,ping and "Practice ping" or "Instance chat preview",13,"gold")
    local first,last=message:match("^(.-) %- (%d+:%d+ remaining)$")
    if first then
        U.fit(c,12,22,278,18,first,14,"text")
        U.fit(c,12,40,278,18,last,14,"text")
    else U.fit(c,12,22,278,34,message,16,"text") end
    f.progress=c:rect(12,61,278,2,"gold")
    c:finish()
    T.footer:Hide()
    f.age=0
    animatePreview(f,0)
    f:Show()
end
local function advance(message)
    local ping=steps[index].target=="threat"
    followUp=false
    index=index+1
    if unlock then P.db.tutorialStep=index end
    draw()
    if message then preview(message,ping) end
end
local function choose(i)
    local step=steps[index]
    if not T.active or not step or not step.choice or not T.wheel.menu:IsShown() then return end
    T.wheel.menu:Hide()
    if i==step.choice then advance(T.wheel.message)
    else draw(i~=7) end
end

-- Practice never changes bindings. Only the visible wheel consumes an
-- unmodified shortcut, and it uses the same validation as a mouse click.
local wheelKeys={"1","2","3","4","5","C"}
local function keyboardEnabled()
    return not P.cfg.wheelMouseOnly and type(T.wheel.menu.SetPropagateKeyboardInput)=="function"
end
local function wheelKey(menu,key)
    if not T.active or not menu:IsShown() or not T.frame:IsShown() or P.read(InCombatLockdown) then return end
    local choice
    if keyboardEnabled() and not P.read(IsModifierKeyDown) and not P.read(GetCurrentKeyBoardFocus) then
        for i,k in ipairs(wheelKeys) do
            if key==k then choice=i; break end
        end
    end
    menu:SetPropagateKeyboardInput(not choice)
    if choice then choose(choice) end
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
    T.outline:ClearAllPoints()
    T.outline:SetPoint("TOPLEFT",button,"TOPLEFT",-2,2)
    T.outline:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",2,-2)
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
            local keys=keyboardEnabled()
            menu:EnableKeyboard(keys)
            if keys then menu:SetPropagateKeyboardInput(true) end
            T.wheel.choices[6].shortcut:SetText(keys and "C" or "")
            menu:Show()
            highlight(T.wheel.choices[step.choice])
        elseif step.after and not followUp then
            followUp=true
            draw()
        else advance(message) end
    end))
end
local function samplePanel(w,h)
    local f=CreateFrame("Frame",nil,T.frame)
    local scale=h and math.min(1,(height-74)/h) or 1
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
local function scene(step)
    T.hud:Hide()
    T.alerts:Hide()
    T.teams:Hide()
    if step.target=="teams" and followUp then return showTeams() end
    local hud=T.hud.ui
    hud.practiceChoice=step.choice
    if step.target=="threat" then
        hud:begin()
        T.hud:SetSize(hud.panelWidth,P.world.drawPractice(hud,followUp))
        hud:finish()
        T.hud:Show()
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
    if P.cfg.wheelMouseOnly then
        lines(c,296,"Mouse-only wheel is on. Turn it off in\nBattle Alerts to use 1–5 and C.",13,"sub")
        return
    end
    local title=keyboardEnabled() and "Keyboard shortcuts while the wheel is open" or "Keyboard shortcuts for the live wheel"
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
        local action=followUp and step.after or step.action
        if step.choice then
            if not keyboardEnabled() then action=step.mouse end
            shortcuts(c,step)
        end
        instruction(c,action)
    end
    if retry then lines(c,257,"Try again. Open the Stables wheel.",13,"gold") end
    U.rule(c,24,370,302)
    local hint=unlock and "Finish all steps to unlock the addon." or "Replay practice with /fpvp tutorial."
    if index==1 then hint="Follow the red border to get started." end
    local footer=T.footer.ui
    footer:begin()
    lines(footer,8,hint.."\nPractice calls never go to chat.",13,"dim")
    footer:finish()
    c:label(374,18,282,26,(step.panel or "Battle HUD").." practice",16,"text")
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
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    f.ui=UI.canvas(f)
    T.footer=CreateFrame("Frame",nil,f)
    T.footer:SetSize(350,68)
    T.footer:SetPoint("TOPLEFT",0,-376)
    T.footer.ui=UI.canvas(T.footer)
    T.preview=CreateFrame("Frame",nil,f)
    T.preview:SetSize(302,68)
    T.preview.ui=UI.canvas(T.preview)
    T.preview:SetScript("OnUpdate",animatePreview)
    T.hud=samplePanel(368)
    T.alerts=samplePanel(368)
    T.teams=samplePanel(P.studio.compactWidth,P.studio.compactHeight)
    T.outline=makeOutline()
    T.wheel=O.practiceWheel(T.hud)
    T.wheel.title:SetText("ST")
    if T.wheel.menu.SetPropagateKeyboardInput then T.wheel.menu:SetScript("OnKeyDown",wheelKey) end
    for i,b in ipairs(T.wheel.choices) do
        b:RegisterForClicks("LeftButtonUp")
        b:SetScript("OnClick",function() choose(i) end)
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
    T.footer:Show()
    draw()
    T.focus()
end
