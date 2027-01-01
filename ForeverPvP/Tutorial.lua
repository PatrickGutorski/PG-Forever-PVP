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
    {view=4,target="view",title="Find the objectives",report=O.estimateReport,
        why="Objectives view adds a row for each\nbase, with capture timers and callouts.",
        action="Click + again to show Objectives."},
    {view=2,target="timer",title="Share a capture timer",report=O.estimateReport,
        why="The Horde is taking Lumber Mill. The\ngold timer shows how long you have.",
        action="Click the chat bubble beside the\nLumber Mill timer."},
    {view=2,target="Stables",choice=3,title="Call for help",
        why="Three enemies are heading for Stables.\nWarn your team with the callout wheel.",
        action="Left-click Stables, then click 3\nat the top of the wheel.",
        report="Lumber Mill contested by Horde - 00:28 remaining"},
    {view=2,target="Stables",choice=6,title="Give the all clear",
        why="Stables is safe again. Clear replaces\nthe incoming warning in Battle Alerts.",
        action="Left-click Stables again, then click\nClear at the bottom of the wheel.",
        report="ST - 3 incoming"},
    {view=2,target="mute",title="Silence alert pings",
        why="Keep reading calls without hearing a\nping. Click the same icon to unmute.",
        action="Click the bell to the left of\nBattle Alerts in this panel.",
        report="ST clear"},
}
local complete={view=2,title="Ready for battle",report="ST clear",
    why="Open the journal with the minimap\nhelmet or /fpvp. Use /fpvp edit to\narrange your HUD outside combat."}
local width,height=766,450
local index,unlock
local draw
local function finish()
    if not T.active or index~=#steps+1 then return end
    T.active=false
    T.frame:Hide()
    if unlock then
        P.db.tutorialStep=nil
        unlock()
        unlock=nil
    end
end
local function advance()
    index=index+1
    if unlock then P.db.tutorialStep=index end
    draw()
end
local function choose(i)
    local step=steps[index]
    if not T.active or not step or not step.choice or not T.wheel.menu:IsShown() then return end
    T.wheel.menu:Hide()
    if i==step.choice then advance()
    elseif i~=7 then draw(true) end
end

-- Read-only canvases ignore all live actions. Only the requested control
-- gets a plain mouse button, positioned by the production renderer.
local function practice(c,key,x,y,w,h)
    local step=steps[index]
    if not step or step.target~=key then return end
    c:rect(x,y,w,h,"mint",3,.13)
    for _,dy in ipairs({0,h-2}) do c:rect(x,y+dy,w,2,"mint",4) end
    for _,dx in ipairs({0,w-2}) do c:rect(x+dx,y,2,h,"mint",4) end
    UI.hit(c,x,y,w,h,function(button)
        if button~="LeftButton" or not T.active or steps[index]~=step then return end
        if not step.choice then return advance() end
        local menu=T.wheel.menu
        menu:ClearAllPoints()
        menu:SetPoint("CENTER",c.frame,"TOPLEFT",x+w/2,-y-h/2)
        menu:Show()
    end)
end
local function samplePanel(x,y,w)
    local f=CreateFrame("Frame",nil,T.frame)
    f:SetPoint("TOPLEFT",x,-y)
    f:SetSize(w,1)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(UI.rgb("bg"))
    local c=UI.canvas(f,true)
    c.panelWidth,c.readOnly,c.practice,c.hit=w,true,practice,function() end
    f.ui=c
    return f
end
local function scene(step)
    local m={map="Arathi Basin",duration=812,bars="1240 / 980",honorGained=380,layout={},events={}}
    O.preview(m)
    local hud=T.hud.ui
    hud:begin()
    T.hud:SetSize(hud.panelWidth,P.drawHUD(hud,m,step.view,m.layout))
    hud:finish()

    -- Local reports go through the normal alert parser without a live match.
    if step.report then
        local text=step.report
        if type(text)=="function" then text=text(m) end
        O.report(m,text,nil,nil,"test")
    end
    local alerts=T.alerts.ui
    alerts.practiceMuted=step==complete
    alerts:begin()
    local h=O.drawAnnouncements(alerts,m)
    if h==0 then O.announcementHeader(alerts,0); h=O.announcementHeaderHeight end
    T.alerts:SetSize(alerts.panelWidth,h)
    alerts:finish()
end
local function lines(c,y,text,size,tint)
    for line in text:gmatch("[^\n]+") do
        U.fit(c,26,y,304,21,line,size,tint)
        y=y+21
    end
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
    for i=1,#steps do
        c:rect(25+(i-1)*44,58,38,4,i<index and "mint" or i==index and "gold" or "track")
    end
    U.fit(c,26,82,302,32,step.title,21,"text")
    lines(c,123,step.why,14,"sub")
    if step==complete then
        U.button(c,26,206,298,unlock and "Unlock Forever PvP" or "Finish practice",finish,true,nil,42)
    else
        c:card(16,190,318,64,"raised")
        c:rect(16,198,3,48,"mint",1)
        lines(c,201,step.action,15,"mint")
    end
    if retry then lines(c,257,"Try again. Open the Stables wheel.",13,"gold") end
    U.rule(c,24,370,302)
    local hint=unlock and "Finish all seven steps to unlock the addon." or "Replay practice with /fpvp tutorial."
    lines(c,384,hint.."\nPractice calls never go to chat.",13,"dim")
    c:label(374,18,282,26,"Battle HUD practice",16,"text")
    if not unlock then
        U.icon(c,718,16,"Close",function() T.active=false; T.frame:Hide() end,"Close practice")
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
    T.hud=samplePanel(374,62,368)
    T.alerts=samplePanel(24,287,302)
    T.wheel=O.practiceWheel(T.hud)
    T.wheel.title:SetText("ST")
    for i,b in ipairs(T.wheel.choices) do
        if i<7 then b.shortcut:SetText("") end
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
    T.active,unlock=true,startAddon
    index=P.db.tutorialStep or 1
    if not steps[index] and index~=#steps+1 then index=1 end
    T.wheel.menu:Hide()
    draw()
    T.focus()
end
