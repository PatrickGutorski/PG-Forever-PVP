local P,cmd=...
local L,cfg=P.layout,P.cfg
local hud,calls,enemies=unpack(L.frames)
-- Emulate WoW's relative anchors and the absolute anchor while dragging.
for _,f in ipairs(L.frames) do
    local point,center,top=f.SetPoint,f.GetCenter,f.GetTop
    function f:GetWidth() return self.width end
    function f:GetHeight() return self.height end
    function f:SetPoint(anchor,target,relative,x,y)
        point(self,anchor,target,relative,x,y)
        self.anchor,self.dx,self.dy=anchor,x,y
    end
    function f:GetCenter()
        if self.x~=hud and self.x~=calls and self.x~=enemies then return center(self) end
        local function shift(p,w) return p:find("LEFT") and -w/2 or p:find("RIGHT") and w/2 or 0 end
        return self.x:GetCenter()+shift(self.y,self.x.width)-shift(self.anchor,self.width)+self.dx
    end
    function f:GetTop()
        if self.x~=hud and self.x~=calls and self.x~=enemies then return top(self) end
        local function shift(p,h) return p:find("TOP") and 0 or p:find("BOTTOM") and -h or -h/2 end
        return self.x:GetTop()+shift(self.y,self.x.height)-shift(self.anchor,self.height)+self.dy
    end
    function f:StartMoving()
        self:SetPoint("TOP",UIParent,"CENTER",L.coordinates(self))
    end
end
local function has(frame,text,rgb)
    for _,label in ipairs(frame.ui.pools.text) do
        if label.visible and label.text==text and (not rgb or label.rgb==rgb) then return true end
    end
    return false
end
local function checkAlertRows(frame,left)
    local count,previous=0,nil
    for _,t in ipairs(frame.ui.pools.tex) do
        if t.visible and t.width==2 and t.height==20 and t.x==left+6 then
            local aligned=false
            for _,label in ipairs(frame.ui.pools.text) do
                if label.visible and label.x==left+14 and label.y==t.y+3 then aligned=true end
            end
            assert(aligned)
            if previous then assert(previous-t.y==P.UI.hud.step) end
            previous=t.y
            count=count+1
        end
    end
    assert(count==P.objectives.alertRows())
end
local editor
local draw=P.studio.editor
function P.studio.editor(ui,v) editor=v; draw(ui,v) end
local function field(label)
    for _,f in ipairs(editor.fields) do if f.label==label then return f end end
    error(label)
end
local function press(label)
    if label=="Reset to 100%" then
        local pools=L.window.ui.pools
        for _,text in ipairs(pools.text) do
            if text.visible and text.text==label then
                for _,hit in ipairs(pools.hits) do
                    if hit.visible and hit.y==text.y and hit.x<=text.x and hit.x+hit.width>=text.x+text.width then
                        return hit.action()
                    end
                end
            end
        end
        error(label)
    end
    if label=="Save" then return editor.save() end
    if label=="Cancel" then return editor.cancel() end
    if label=="Reset layout" then return editor.reset() end
    if label=="Attached" or label=="Separate" then
        local f=field("Placement")
        if f.value~=label then f.change() end
        return
    end
    if label=="Scale" then return field("Scale").edit(255,189,203,33) end
    for i=1,16 do
        if editor.state==label or editor.map==label then return end
        if label=="Arathi Basin" or label=="Warsong Gulch" or label=="Alterac Valley" or label=="Darkspear Islands" then
            editor.nextMap()
        else editor.nextState() end
    end
    error(label)
end
-- A local scale of 1 inherits WoW's scale, including when the game UI is scaled down.
do
    local effective=rawget(UIParent,"GetEffectiveScale")
    function UIParent:GetEffectiveScale() return .8 end
    local saved,dashboard=cfg.hudScale,cfg.dashboardScale
    L.open(1)
    local slider=L.window.ui.pools.sliders[1]
    assert(slider:IsShown() and slider.min==50 and slider.max==200 and slider.step==1)
    assert(slider.value==100 and hud.scale==1 and L.scale(1,{scale=1.1})==1.1)
    slider:SetValue(137)
    assert(slider.readout.text=="137%" and hud.scale==1.37 and enemies.scale==1.37 and calls.scale==1)
    assert(cfg.hudScale==saved and cfg.dashboardScale==dashboard)
    slider.scripts.OnMouseUp(slider,"LeftButton")
    assert(field("Scale").value=="137%" and L.draft.hudScale==1.37)
    L.draft.x,L.draft.y,L.draft.hudWidth,L.draft.callScale=35,42,415,1.15
    L.refresh()
    press("Reset to 100%")
    assert(slider.value==100 and slider.readout.text=="100%" and L.draft.hudScale==1)
    assert(hud.scale==1 and enemies.scale==1 and calls.scale==1.15)
    assert(L.draft.x==35 and L.draft.y==42 and hud.width==415)
    assert(cfg.hudScale==saved and cfg.dashboardScale==dashboard)
    slider:SetValue(137)
    slider.scripts.OnMouseUp(slider,"LeftButton")
    editor.select(3)
    assert(not slider:IsShown() and not has(L.window,"Reset to 100%"))
    press("Separate")
    assert(slider:IsShown() and slider.value==100)
    slider:SetValue(85)
    slider.scripts.OnMouseUp(slider,"LeftButton")
    assert(enemies.scale==.85 and hud.scale==1.37)
    press("Reset to 100%")
    assert(slider.value==100 and enemies.scale==1 and L.draft.worldFree and hud.scale==1.37)
    editor.reset()
    assert(not slider:IsShown() and hud.scale==1 and enemies.scale==1)
    editor.select(1)
    assert(slider:IsShown() and slider.value==100)
    slider:SetValue(115)
    slider.scripts.OnMouseUp(slider,"LeftButton")
    editor.cancel()
    assert(cfg.hudScale==saved and cfg.dashboardScale==dashboard)
    UIParent.GetEffectiveScale=effective
end
L.open(2)
assert(not has(hud,"Battle Alerts") and has(calls,"3 Incoming") and calls:IsShown())
checkAlertRows(calls,0)
assert(not P.announcementPanel:IsShown())
local function input(label,n)
    field(label).edit(255,189,203,33)
    L.input:SetText(tostring(n))
    L.input.scripts.OnEnterPressed()
end
input("Scale",125)
input("Width",375)
assert(calls.scale==1.25 and calls.width==375)
editor.toggleGrid()
assert(L.grid:IsShown())
editor.toggleGrid()
editor.reset()
assert(L.draft.hudCentered and not L.draft.x and not L.draft.y)
assert(calls.x==hud and calls.anchor=="TOPLEFT" and calls.y=="TOPRIGHT" and calls.dx==4 and calls.dy==0)
assert(enemies.x==hud and enemies.anchor=="TOP" and enemies.y=="BOTTOM" and enemies.dx==0 and enemies.dy==-4)
press("Separate")
local shift=IsShiftKeyDown
do
    local d=L.draft
    d.worldFree=true
    d.x,d.y=-200,200
    d.callScale,d.callX,d.callY=.5,104,400
    d.worldX,d.worldY=304,200
    L.refresh()
    enemies.scripts.OnDragStart()
    assert(calls.x==UIParent and hud.x==UIParent)
    enemies.cx,enemies.top=324,180
    enemies.scripts.OnDragStop()
    assert(d.x==-200 and d.y==200 and d.callX==104 and d.callY==400)
    assert(d.worldX==324 and d.worldY==180)
    field("X").change()
    assert(d.x==-200 and d.callX==105 and d.worldX==324)
    field("X").edit(255,189,203,33)
    L.input:SetText("1000")
    L.input.scripts.OnEnterPressed()
    assert(d.worldX==324 and d.callX==1000 and d.x==-200)
    IsShiftKeyDown=function() return true end
    calls.scripts.OnDragStart()
    IsShiftKeyDown=shift
    calls.cx,calls.top=106,398
    calls.scripts.OnDragStop()
    assert(d.x==-200 and d.worldX==324 and d.callY==398)
    press("Attached")
    assert(calls.x==hud and d.callAttached and not has(L.window,"Start"))
    assert(not has(L.window,"Position options") and not has(L.window,"Right"))
    field("Panel gap").change()
    calls.scripts.OnDragStart()
    calls.cx,calls.top=d.x+(hud.width+calls.width)/2+5,176
    calls.scripts.OnUpdate(calls)
    assert(L.guide:IsShown() and has(L.guide,"Right  •  Gap 5  •  Offset 24"))
    calls.scripts.OnDragStop()
    assert(d.x==-200 and d.y==200 and d.callDock.offset==24 and calls.x==hud)
    editor.select(3)
    press("Attached")
    field("Attach to").change()
    assert(enemies.x==calls)
    hud.scripts.OnDragStart()
    assert(calls.groupOutline:IsShown() and enemies.groupOutline:IsShown())
    hud.cx,hud.top=-120,220
    hud.scripts.OnDragStop()
    assert(d.x==-120 and d.y==220 and calls.x==hud and enemies.x==calls)
    assert(not calls.groupOutline:IsShown())
    editor.select(2)
    assert(not field("Attach to").change)
    editor.select(1)
    local slider=L.window.ui.pools.sliders[1]
    slider:SetValue(135)
    assert(hud.scale==1.35 and calls.scale==1.35 and enemies.scale==1.35)
    slider:SetValue(100)
    slider.scripts.OnMouseUp(slider,"LeftButton")
    editor.select(2)
    calls.scripts.OnDragStart()
    calls.cx,calls.top=-445,220
    calls.scripts.OnDragStop()
    assert(d.callDock.side=="Left" and calls.x==hud)
    calls.scripts.OnDragStart()
    calls.cx=calls.cx-65
    calls.scripts.OnDragStop()
    assert(not d.callAttached and enemies.x==calls)
    press("Attached")
    assert(d.callDock.side=="Left")
    press("Separate")
    editor.select(3)
    press("Separate")
    editor.select(2)
    d.worldFree,d.callScale,d.worldDock=nil,nil,nil
end
for _,scale in ipairs({1,1.2,.8,1.13}) do
    L.draft.scale=scale
    L.draft.x,L.draft.y=-137,217
    L.refresh()
    local function drop(x,y)
        calls.cx,calls.top=x,y
        calls.scripts.OnDragStart()
        assert(L.guide:IsShown())
        calls.scripts.OnUpdate(calls)
        calls.scripts.OnDragStop()
        assert(not L.guide:IsShown() and not calls.scripts.OnUpdate)
    end
    assert(not L.draft.snapGrid and not L.grid:IsShown())
    calls.scripts.OnDragStart()
    calls.cx,calls.top=188,214
    assert(not L.guide:IsShown())
    calls.scripts.OnDragStop()
    assert(math.abs(L.draft.callX-188)<.001 and math.abs(L.draft.callY-214)<.001)
    editor.toggleGrid()
    assert(L.draft.snapGrid and L.grid:IsShown())
    drop(301,-71)
    local left=(L.draft.callX-calls.width/2)*scale
    assert(math.abs(left-32*math.floor((301-calls.width/2)*scale/32+.5))<.001)
    assert(math.abs(L.draft.callY*scale/32-math.floor(-71*scale/32+.5))<.001)
    assert(math.abs(L.guide.cx-L.draft.callX)<.001 and math.abs(L.guide.top-L.draft.callY)<.001)
    drop(-600/scale+calls.width/2,400/scale)
    assert(math.abs((L.draft.callX-calls.width/2)*scale+576)<.001)
    assert(math.abs(L.draft.callY*scale-384)<.001)
    editor.toggleGrid()
end
editor.cancel()
assert(not L.draft and not cfg.callAttached)
L.open(2)
do
    local slider=L.window.ui.pools.sliders[1]
    slider:SetValue(125)
    slider.scripts.OnMouseUp(slider,"LeftButton")
end
input("X",100)
input("Y",200)
editor.save()
local savedX,savedY=cfg.callX,cfg.callY
-- Persist a chain across editor sessions, including hidden parents and Cancel.
cmd("edit")
editor.select(2)
press("Attached")
field("Attach to").change()
calls.scripts.OnDragStart()
local tx,ty=L.coordinates(enemies)
calls.cx=tx+(enemies.width+calls.width)/2+4
calls.top=ty-enemies.height+calls.height
calls.scripts.OnDragStop()
field("Panel gap").change()
press("Save")
assert(cfg.callAttached and cfg.callDock.parent==3 and cfg.callDock.gap==5)
cmd("edit")
editor.select(2)
assert(calls.x==enemies and calls.anchor=="BOTTOMLEFT" and calls.y=="BOTTOMRIGHT")
assert(calls.scale==hud.scale and enemies.scale==hud.scale)
assert(not has(L.window,"Position options"))
field("Panel gap").change("RightButton")
assert(L.draft.callDock.gap==4 and cfg.callDock.gap==5)
press("Separate")
assert(calls.scale==1.25 and L.draft.callX==savedX and L.draft.callY==savedY)
press("Cancel")
assert(cfg.callAttached and cfg.callDock.gap==5)
do
    local w=P.world
    local visible=w.panel:IsShown()
    w.panel:Hide()
    L.place(P.announcementPanel,2,cfg)
    assert(P.announcementPanel.x==UIParent and P.announcementPanel.scale==cfg.callScale)
    w.panel:Show()
    L.place(P.announcementPanel,2,cfg)
    assert(P.announcementPanel.x==w.panel and cfg.callDock.parent==3)
    if not visible then w.panel:Hide() end
end
L.open(1)
input("Width",422)
editor.select(2)
input("Width",900)
editor.select(3)
input("Width",450)
editor.save()
assert(P.hud.width==422 and P.announcementPanel.width==520 and P.world.panel.width==450)
L.open(1)
editor.reset()
editor.save()
assert(P.hud.width==368 and P.announcementPanel.width==272)
assert(P.window:IsShown())

-- Exercise live handles over the real HUDs, separate from the editor samples.
do
    local battle,alerts,tracker=P.hud,P.announcementPanel,P.world.panel
    local oldAlt,oldCombat=IsAltKeyDown,InCombatLockdown
    local alt,combat=false,false
    IsAltKeyDown=function() return alt end
    InCombatLockdown=function() return combat end
    local function update(event)
        battle.altDrag.scripts.OnEvent(battle.altDrag,event or "MODIFIER_STATE_CHANGED")
    end
    local function start(f,button)
        f.altDrag.scripts.OnDragStart(f.altDrag,button or "LeftButton")
    end
    local function stop(f)
        f.altDrag.scripts.OnDragStop(f.altDrag)
        assert(not L.moving and not L.guide:IsShown())
    end
    local visibility=cfg.visibility
    cfg.visibility={[L.area()]={true,true,true}}
    cfg.callScale=.5
    P.render()
    for _,f in ipairs({battle,alerts,tracker}) do
        assert(f:IsShown() and not f.altDrag:IsShown())
        function f:GetWidth() return self.width end
        function f:GetHeight() return rawget(self,"h") or self.height end
        function f:StartMoving() self:SetPoint("TOP",UIParent,"CENTER",L.coordinates(self)) end
        start(f)
        assert(not L.moving)
    end
    alt=true
    update()
    assert(battle.altDrag:IsShown() and alerts.altDrag:IsShown() and tracker.altDrag:IsShown())
    start(battle,"RightButton")
    assert(not L.moving)
    start(battle)
    assert(L.moving.bounds)
    battle.cx,battle.top=-110,140
    P.render()
    stop(battle)
    assert(cfg.x==-110 and cfg.y==140 and alerts.x==battle and tracker.x==battle)
    start(alerts)
    alerts.cx,alerts.top=cfg.x-(battle.width+alerts.width)/2-4,cfg.y
    stop(alerts)
    assert(cfg.callAttached and cfg.callDock.side=="Left" and alerts.x==battle)
    start(alerts)
    alerts.cx,alerts.top=395,270
    alt=false
    update()
    stop(alerts)
    assert(not cfg.callAttached and cfg.callX==790 and cfg.callY==540 and alerts.scale==.5)
    assert(not battle.altDrag:IsShown() and not tracker.altDrag:IsShown())
    alt=true
    update()
    start(tracker)
    tracker.cx,tracker.top=340,-180
    P.world.draw()
    stop(tracker)
    assert(cfg.worldFree and cfg.worldX==340 and cfg.worldY==-180)
    start(tracker)
    tracker.cx,tracker.top=80,60
    combat=true
    update("PLAYER_REGEN_DISABLED")
    assert(not L.moving and not tracker.altDrag:IsShown() and tracker.cx==340 and tracker.top==-180)
    start(tracker)
    assert(not L.moving)
    combat=false
    update("PLAYER_REGEN_ENABLED")
    assert(tracker.altDrag:IsShown())
    -- Moving a fallback position must not destroy the link to a hidden parent.
    cfg.hidden,cfg.worldFree=true,nil
    P.render()
    start(tracker)
    tracker.cx,tracker.top=50,130
    stop(tracker)
    assert(not cfg.worldFree and cfg.worldX==50 and cfg.worldY==130)
    cfg.hidden=false
    P.render()
    assert(tracker.x==battle)
    alt=false
    update()
    IsAltKeyDown,InCombatLockdown=oldAlt,oldCombat
    cfg.visibility=visibility
    for _,f in ipairs({battle,alerts,tracker}) do f.GetWidth,f.GetHeight,f.StartMoving=nil,nil,nil end
    L.open()
    editor.reset()
    editor.save()
end
return press
