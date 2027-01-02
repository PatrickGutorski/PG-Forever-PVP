local addon,P=...
local media="Interface\\AddOns\\"..addon.."\\Media\\"
local O=P.objectives
local L={}
P.layout=L

-- Missing overrides use the same defaults on new and existing accounts.
L.areas={
    {"world","Open world",true,false,true},
    {"city","Capital cities",true,false,false},
    {"pvp","Battlegrounds",true,true,false},
    {"party","Dungeons",false,false,false},
    {"raid","Raids",false,false,false},
}
local defaults={}
for _,area in ipairs(L.areas) do defaults[area[1]]=area end
local capitals={["Stormwind City"]=true,Stormwind=true,Ironforge=true,Darnassus=true,
    Orgrimmar=true,Undercity=true,["Thunder Bluff"]=true}
function L.area()
    local inside,kind=P.read(IsInInstance)
    if not kind then kind=select(2,P.read(GetInstanceInfo)) end
    if kind=="party" or kind=="raid" or kind=="pvp" then return kind end
    if P.d and P.d.live then return "pvp" end
    if inside and (not kind or kind=="none") then return "party" end
    local id=P.read(C_Map and C_Map.GetBestMapForUnit,"player")
    if (type(id)=="number" and id>=1453 and id<=1458) or capitals[P.read(GetRealZoneText)] then return "city" end
    return "world"
end
function L.enabled(i,area,cfg)
    local visibility=(cfg or P.cfg).visibility
    local overrides=visibility and visibility[area]
    if overrides and overrides[i]~=nil then return overrides[i] end
    return defaults[area][i+2]
end
function L.toggleArea(cfg,i,area)
    local enabled=L.enabled(i,area,cfg)
    cfg.visibility=cfg.visibility or {}
    cfg.visibility[area]=cfg.visibility[area] or {}
    cfg.visibility[area][i]=not enabled
end
function L.visible(i)
    return L.enabled(i,L.area())
end

-- Samples read the saved panel preferences, but Save only writes layout keys.
local gridStep=32
local keys={"snapGrid","hudWidth","callWidth","worldWidth","hudScale","callScale","worldScale","x","y",
    "callX","callY","worldX","worldY","worldFree",
    "callAttached","callDock","worldDock","hudCentered"}
local panels={
    {name="Battle",width="hudWidth",defaultWidth=O.hudWidth,minWidth=320,maxWidth=600,scale="hudScale",x="x",y="y"},
    {name="Alerts",width="callWidth",defaultWidth=O.announcementWidth,minWidth=240,maxWidth=520,scale="callScale",x="callX",y="callY",dock="callDock"},
    {name="Threats",width="worldWidth",defaultWidth=O.hudWidth,minWidth=320,maxWidth=600,scale="worldScale",x="worldX",y="worldY",dock="worldDock"},
}
-- Old profiles store a single scale. Leave it as the fallback for untouched panels.
function L.scale(i,cfg)
    return cfg[panels[i].scale] or cfg.scale or 1
end
-- Width is in unscaled UI units. Attached panels inherit scale only.
local function panelWidth(p,value)
    return math.max(p.minWidth,math.min(p.maxWidth,math.floor((tonumber(value) or p.defaultWidth)+.5)))
end
function L.width(i,cfg)
    local p=panels[i]
    return panelWidth(p,cfg[p.width])
end
local maps={
    {"ab","Arathi Basin","Blacksmith defended","1240 / 980"},
    {"av","Alterac Valley","Tower Point assaulted"},
    {"wsg","Warsong Gulch","Flag returned","2 / 1"},
    {"di","Darkspear Islands","Battle has begun"},
}
local mapNames={}
for i,map in ipairs(maps) do mapNames[i]=map[2] end
local states={"Small","Score","Objectives","Battle Alerts","Waiting","Estimated",
    "Countdown","Starting","AFK","Inactive","Win","Loss","Partial","Unknown","Outside battle"}
local flagStates={unpack(states)}
table.insert(flagStates,4,"Flag carried")
local function hasFlag(map)
    return map[1]=="wsg" or map[1]=="di"
end
-- Saved IDs predate Score. View 3 is the match summary.
L.views={[1]="Small",[4]="Score",[2]="Objectives"}
function L.viewFor(map)
    local scene=O.scene(map)
    local mode=P.cfg.mapViews and P.cfg.mapViews[scene] or P.cfg.bgView
    return L.views[mode] and mode or 2
end
function L.rememberView(map,mode)
    local scene=O.scene(map)
    if scene~="Dusk" then
        local fallback=L.views[P.cfg.bgView] and P.cfg.bgView or 2
        P.cfg.mapViews=P.cfg.mapViews or {Frost=fallback,Basin=fallback,Pines=fallback,Isles=fallback}
        P.cfg.mapViews[scene]=mode
    end
    P.cfg.bgView=mode
end
function L.nextView(current)
    if current==1 then return 4 end
    if current==4 then return 2 end
    return 1
end

-- HUD and Settings share a single pending view. Never resize the objective
-- list away from its protected launchers or apply a choice to another match.
local pendingMatch,pendingMode
function L.pendingView(m)
    if m and m==pendingMatch then return pendingMode end
end
function L.selectView(map,mode)
    L.rememberView(map,mode)
    local m=P.d.live
    if not m or O.scene(m.map)~=O.scene(map) then return end
    pendingMatch,pendingMode=nil,nil
    if mode~=P.view and O.rowsLocked(m) then
        pendingMatch,pendingMode=m,mode
    else
        P.view=mode
    end
end
function L.applyPendingView()
    if not pendingMatch then return end
    if pendingMatch==P.d.live and not pendingMatch.ended and not pendingMatch.result then
        if O.rowsLocked(pendingMatch) then return end
        P.view=pendingMode
    end
    pendingMatch,pendingMode=nil,nil
    return true
end

local function sample(map,state,cfg)
    local m={map=map[2],events={{text=map[3],at=time()}},duration=812,bars=map[4],
        killingBlows=8,honorableKills=42,deaths=3,damageDone=124820,healingDone=12460,
        honorGained=380,rp=90,layout=cfg}
    if state=="Waiting" or state=="Estimated" or state=="Countdown" or state=="Starting" then
        m.duration,m.honorGained,m.bars,m.events=0,0,nil,{}
        m.waiting=state=="Waiting"
        m.estimatedStart=state=="Estimated"
        m.previewSeconds=m.estimatedStart and 60 or state=="Countdown" and 45 or state=="Starting" and 8 or nil
    else
        O.preview(m,state=="Flag carried")
        m.debugAnnouncements=state=="Battle Alerts"
        if state=="Objectives" or m.debugAnnouncements then O.previewAnnouncements(m) end
        if state=="AFK" then m.warning="AFK est. 00:45"
        elseif state=="Inactive" then m.warning="PvP! 00:20"
        elseif state=="Win" or state=="Loss" or state=="Partial" or state=="Unknown" then m.result=state end
    end
    return m,m.result and 3 or state=="Small" and 1 or state=="Score" and 4 or 2
end

-- Dock records are replaced, never mutated, so Cancel preserves the saved layout.
local defaultsDock={
    [2]={parent=1,side="Right",align="Start",offset=0,gap=4},
    [3]={parent=1,side="Bottom",align="Center",offset=0,gap=4},
}
-- First unlock and Reset layout share the same anchors. Replays keep saved positions.
function L.firstLayout(cfg)
    cfg.hudCentered,cfg.callAttached,cfg.worldFree=true,true,nil
    cfg.callDock,cfg.worldDock=defaultsDock[2],defaultsDock[3]
end
local function dock(i,cfg)
    return cfg[panels[i].dock] or defaultsDock[i]
end
local function attached(i,cfg)
    return (i==2 and cfg.callAttached) or (i==3 and not cfg.worldFree)
end
local function parent(i,cfg)
    if not attached(i,cfg) then return end
    local id=dock(i,cfg).parent
    if id~=5-i then return 1 end
    if attached(id,cfg) and dock(id,cfg).parent==i then return 1 end
    return id
end
local function follows(i,id,cfg,frames)
    while i do
        if frames and not frames[i]:IsShown() then return false end
        if id==i then return true end
        i=parent(i,cfg)
    end
    return false
end
local sides={"Top","Right","Bottom","Left"}
local alignments={"Start","Center","End"}
local opposite={Top="Bottom",Right="Left",Bottom="Top",Left="Right"}
local function vertical(side) return side=="Left" or side=="Right" end
local function point(side,alignment)
    local edge=side:upper()
    if alignment=="Center" then return edge end
    local start=alignment=="Start"
    if vertical(side) then return (start and "TOP" or "BOTTOM")..edge end
    return edge..(start and "LEFT" or "RIGHT")
end
local function dockOffsets(d)
    if vertical(d.side) then return d.side=="Left" and -d.gap or d.gap,-d.offset end
    return d.offset,d.side=="Bottom" and -d.gap or d.gap
end
-- Native relative anchors track live height changes without rewriting saved offsets.
function L.place(f,i,cfg,hud)
    local p=panels[i]
    local id=attached(i,cfg) and parent(i,cfg)
    local target
    if id then
        if cfg==L.draft then target=L.frames[id]
        elseif id==1 then target=hud or P.hud
        elseif id==2 then target=P.announcementPanel
        else target=P.world and P.world.panel end
    end
    f:ClearAllPoints()
    local visible=target and (cfg==L.draft or target:IsShown() and (id~=1 or not cfg.hidden))
    f:SetScale(visible and target:GetScale() or L.scale(i,cfg))
    if visible then
        local d=dock(i,cfg)
        f:SetPoint(point(opposite[d.side],d.align),target,point(d.side,d.align),dockOffsets(d))
    elseif cfg[p.x] and cfg[p.y] then
        f:SetPoint("TOP",UIParent,"CENTER",cfg[p.x],cfg[p.y])
    elseif i==1 and cfg.hudCentered then f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    elseif i==1 then f:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-55,-195)
    elseif i==2 then f:SetPoint("TOP",UIParent,"TOP",0,-36)
    else f:SetPoint("TOP",UIParent,"CENTER",320,180) end
end
function L.coordinates(f)
    local scale=f:GetScale()
    return f:GetCenter()-UIParent:GetWidth()/(2*scale),f:GetTop()-UIParent:GetHeight()/(2*scale)
end

local function free(i)
    return not parent(i,L.draft)
end
local function copyLayout(from,to)
    for _,key in ipairs(keys) do to[key]=from[key] end
end
local function drawGrid()
    local ui=L.grid.ui
    ui:begin()
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    for x=w/2%gridStep,w,gridStep do ui:art("Strip",x,0,1,h,"sub",0,.14) end
    for y=h/2%gridStep,h,gridStep do ui:art("Strip",0,y,w,1,"sub",0,.14) end
    ui:art("Strip",w/2,0,1,h,"mint",1,.6)
    ui:art("Strip",0,h/2,w,1,"mint",1,.6)
    ui:finish()
end
local function updateGrid(cfg)
    if cfg.snapGrid then drawGrid(); L.grid:Show() else L.grid:Hide() end
end
local function outline(ui,x,y,w,h,tint)
    ui:art("Strip",x,y,w,1,tint,3)
    ui:art("Strip",x,y+h-1,w,1,tint,3)
    ui:art("Strip",x,y,1,h,tint,3)
    ui:art("Strip",x+w-1,y,1,h,tint,3)
end
local function drawSample(i,visible)
    local f,cfg=L.frames[i],L.draft
    local ui=f.ui
    ui:begin()
    local width=L.width(i,cfg)
    ui.panelWidth=width
    local height
    if i==1 then height=L.drawHUD(ui,L.match,L.view,cfg)
    elseif i==2 then height=L.drawCalls(ui,L.alertSample or L.match)
    else height=P.world.drawSample(ui,cfg) end
    outline(ui,0,0,width,height,i==L.selected and "mint" or "sub")
    if not free(i) then ui:icon("Linked",width-63,7,14,"mint") end
    f:SetSize(width,height)
    ui:finish()
    if free(i) then f.grip:Show() else f.grip:Hide() end
    f:SetAlpha(visible and 1 or .55)
    L.place(f,i,cfg,L.frames[1])
    f:Show()
end
local function scene()
    local cfg=L.draft
    local state=L.state
    if state=="Outside battle" then
        L.match,L.view=nil,1
    else
        L.match,L.view=sample(maps[L.map],state,cfg)
    end
    -- Reuse the live sample when it already contains alert reports.
    -- Give every other state an independent sample, including outside battle.
    L.alertSample=nil
    if state~="Battle Alerts" and (state~="Objectives" or cfg.showAnnouncements==false) then
        L.alertSample=sample(maps[L.map],"Battle Alerts",cfg)
    end
    -- Release previous links before reversing a chain.
    L.frames[2]:ClearAllPoints()
    L.frames[3]:ClearAllPoints()
    drawSample(1,not cfg.hidden)
    drawSample(2,cfg.showAnnouncements~=false)
    drawSample(3,cfg.nearby~=false)
    if parent(2,cfg)==3 then L.place(L.frames[2],2,cfg) end
    L.frames[L.selected]:Raise()
end

local function clamp(f,sx,sy)
    local scale,w,h=f:GetScale(),f:GetWidth(),f:GetHeight()
    local right=math.max(0,(UIParent:GetWidth()/scale-w)/2)
    local top=UIParent:GetHeight()/(2*scale)
    return math.max(-right,math.min(right,sx)),math.min(top,math.max(h-top,sy))
end

local function setPosition(i,x,y)
    local p=panels[i]
    L.draft[p.x],L.draft[p.y]=x,y
end

local minScale,maxScale=50,200
local function panelScale(percent)
    return math.max(minScale,math.min(maxScale,math.floor(percent+.5)))/100
end

-- Share the edit box between coordinates, width and the scale percentage.
local function finishInput(apply)
    local key=L.editKey
    if not key then return end
    local field=L.input
    L.editKey=nil
    local text=field:GetText()
    field:ClearFocus()
    field:Hide()
    if not apply or not L.draft or text==L.originalText then return end
    if key=="scale" then text=text:gsub("%%%s*$","") end
    local value=text:match("^%s*[+-]?%d+%.?%d*%s*$") and tonumber(text)
    if not value then return end
    if key=="width" then
        local p=panels[L.selected]
        L.draft[p.width]=panelWidth(p,value)
        return true
    elseif key=="scale" then
        L.draft[panels[L.selected].scale]=panelScale(value)
        return true
    end
    local f=L.frames[L.selected]
    local x,y=L.coordinates(f)
    if key==1 then x=value else y=value end
    setPosition(L.selected,clamp(f,x,y))
    L.place(f,L.selected,L.draft)
    return true
end

local function editValue(n,left,top,w,h)
    if finishInput(true) then L.refresh() end
    local x,y=L.coordinates(L.frames[L.selected])
    local field=L.input
    L.editKey=n
    field:ClearAllPoints()
    if n=="width" then
        L.originalText=tostring(L.width(L.selected,L.draft))
    elseif n=="scale" then
        L.originalText=string.format("%.0f",L.scale(L.selected,L.draft)*100)
    else
        L.originalText=string.format("%.0f",n==1 and x or y)
    end
    field:SetPoint("TOPLEFT",left,-top)
    field:SetSize(w or 70,h or 32)
    field:SetText(L.originalText)
    field:Show()
    field:SetFocus()
    field:HighlightText()
end

local function selectMap(n)
    L.map=n
    if L.state=="Flag carried" and not hasFlag(maps[n]) then L.state="Objectives"
    elseif L.state=="Outside battle" then L.state=L.views[L.viewFor(maps[n][2])] end
end

local function canParent(i,id,cfg)
    return (id==1 or id==5-i)
        and not follows(id,i,cfg)
end
local function validSide(i,id,side,cfg)
    if not canParent(i,id,cfg) then return false end
    local other=5-i
    if parent(other,cfg)==i and opposite[dock(other,cfg).side]==side then return false end
    if id==other and attached(other,cfg) then
        return opposite[dock(other,cfg).side]~=side
    end
    return not (attached(other,cfg) and parent(other,cfg)==id and dock(other,cfg).side==side)
end
local function setDock(i,id,side,alignment,offset,gap)
    if not canParent(i,id,L.draft) then id=1 end
    if not validSide(i,id,side,L.draft) then
        for _,v in ipairs(sides) do
            if validSide(i,id,v,L.draft) then side=v; break end
        end
    end
    L.draft[panels[i].dock]={parent=id,side=side,align=alignment,offset=offset,gap=gap}
end
local slide
local function placement(i,mode)
    local cfg,p=L.draft,panels[i]
    local wasFree=free(i)
    if mode=="Separate" and not wasFree and not cfg[p.x] then
        local source=L.frames[i]
        local x,y=L.coordinates(source)
        local ratio=source:GetScale()/L.scale(i,cfg)
        x,y=x*ratio,y*ratio
        setPosition(i,x,y)
    end
    if i==2 then
        cfg.callAttached=mode=="Attached"
    else cfg.worldFree=mode=="Separate" end
    if mode=="Attached" then
        local d=dock(i,cfg)
        local side=d.side
        if not cfg[p.dock] and i==2 and select(1,L.coordinates(L.frames[1]))>0 then side="Left" end
        -- Preserve the edge and offset on the first attachment of an aligned panel.
        if wasFree and not cfg[p.dock] and L.frames[i]:GetScale()==L.frames[1]:GetScale() then
            local _,_,near=slide(i,cfg,L.frames,L.coordinates(L.frames[i]))
            if near then d,side=near,near.side end
        end
        setDock(i,d.parent,side,d.align,d.offset,d.gap)
    end
end

local function resetDraft()
    local cfg=L.draft
    copyLayout({},cfg)
    L.firstLayout(cfg)
    cfg.snapGrid=false
    cfg.hudScale,cfg.callScale,cfg.worldScale=1,1,1
    updateGrid(cfg)
end

local function scaleFollowers(i,scale)
    for id=2,3 do
        if id~=i and follows(id,i,L.draft) then L.frames[id]:SetScale(scale) end
    end
end

local function editorControls(ui,change)
    local D,cfg,i=P.studio,L.draft,L.selected
    local p=panels[i]
    local v={w=D.editorWidth,h=D.editorHeight,selected=i,grid=cfg.snapGrid,fields={},
        maps=mapNames,map=L.map,states=hasFlag(maps[L.map]) and flagStates or states}
    for n,state in ipairs(v.states) do
        if state==L.state then v.state=n; break end
    end
    L.window:SetSize(v.w,v.h)
    local function step(button) return button=="RightButton" and -1 or 1 end
    v.select=change(function(n) L.selected=n end)
    v.selectMap=change(selectMap)
    v.selectState=change(function(n) L.state=v.states[n] end)
    v.toggleGrid=change(function() cfg.snapGrid=not cfg.snapGrid; updateGrid(cfg) end)
    v.reset=change(resetDraft)
    v.save=function() L.close(true) end
    v.cancel=function() L.close(false) end

    local function field(label,value,tip,fn,key)
        local entry={label=label,value=tostring(value),tip=tip,change=fn and change(fn)}
        if key then entry.edit=function(x,y,w,h) editValue(key,x,y,w,h) end end
        v.fields[#v.fields+1]=entry
        return entry
    end
    local anchored=attached(i,cfg)
    if i>1 then
        local mode=anchored and "Attached" or "Separate"
        field("Placement",mode,"Cycle placement. Drag an attached panel away to detach it.",function()
            placement(i,anchored and "Separate" or "Attached")
        end)
    end
    local function delta(button) return step(button)*(P.read(IsShiftKeyDown) and 10 or 1) end
    if anchored then
        local d,id=dock(i,cfg),parent(i,cfg)
        local other=id==1 and 5-i or 1
        field("Attach to",panels[id].name,"Drag along an edge to reposition.",canParent(i,other,L.draft) and function()
            setDock(i,other,d.side,d.align,0,d.gap)
        end or nil)
        field("Panel gap",d.gap,"0–64 px • Shift-click for ±10",function(button)
            setDock(i,id,d.side,d.align,d.offset,math.max(0,math.min(64,d.gap+delta(button))))
        end)
    else
        local percent=math.floor(L.scale(i,cfg)*100+.5)
        local function setScale(value)
            cfg[p.scale]=panelScale(value)
        end
        local tip="100% follows WoW's UI scale. Drag the slider or click the percentage to type 50–200%."
        local scale=field("Scale",percent.."%",tip,setScale,"scale")
        scale.slider={low=minScale,high=maxScale,value=percent,preview=function(value)
            setScale(value)
            L.frames[i]:SetScale(cfg[p.scale])
            scaleFollowers(i,cfg[p.scale])
        end}
        local x,y=L.coordinates(L.frames[i])
        for n,label in ipairs({"X","Y"}) do
            field(label,string.format("%.0f",n==1 and x or y),"Shift-click for ±10",function(button)
                local a,b=L.coordinates(L.frames[i])
                local offset=delta(button)
                setPosition(i,clamp(L.frames[i],a+(n==1 and offset or 0),b+(n==2 and offset or 0)))
            end,n)
        end
    end
    field("Width",L.width(i,cfg),p.minWidth.."–"..p.maxWidth.." px • Shift-click for ±10",function(button)
        cfg[p.width]=panelWidth(p,L.width(i,cfg)+delta(button))
    end,"width")
    D.editor(ui,v)
end

local function controls()
    local ui=L.window.ui
    ui:begin()
    local function change(fn)
        return function(...) finishInput(true); fn(...); L.refresh() end
    end
    editorControls(ui,change)
    ui:finish()
end

function L.update()
    if P.d.live~=L.live or P.read(InCombatLockdown) then
        L.close(false,true)
    elseif L.match and L.match.debugAnnouncements and not L.moving and not L.resizing then
        drawSample(1,not L.draft.hidden)
        drawSample(2,L.draft.showAnnouncements~=false)
    end
end

function L.refresh()
    scene()
    controls()
end

-- Keep the corner on a grid line even when the nearest line is off screen.
local function gridLine(value,low,high)
    local first,last=math.ceil(low/gridStep),math.floor(high/gridStep)
    if first>last then return value end
    return math.max(first,math.min(last,math.floor(value/gridStep+.5)))*gridStep
end

-- Top-center coordinates in the parent's scale. The nearest edge determines
-- the perpendicular axis; movement along it changes only the alignment offset.
slide=function(i,cfg,frames,x,y)
    local id=parent(i,cfg)
    local f,target=frames[i],frames[id]
    local tx,ty=L.coordinates(target)
    local tw,th=target:GetWidth(),target:GetHeight()
    local w,h=f:GetWidth(),f:GetHeight()
    local d=dock(i,cfg)
    local dx,dy=x-tx,ty-y+(h-th)/2
    local horizontal=math.abs(dx)-(tw+w)/2
    local upright=math.abs(dy)-(th+h)/2
    local side=horizontal>upright and (dx>0 and "Right" or "Left") or (dy>0 and "Bottom" or "Top")
    local distance=math.max(horizontal,upright)
    if distance>d.gap+26/f:GetScale() then return end
    if not validSide(i,id,side,cfg) then
        -- A blocked edge must not silently detach a panel over its sibling.
        if not validSide(i,id,d.side,cfg) then return end
        side=d.side
    end
    local v=vertical(side)
    local along=v and ty-y or x-tx+(tw-w)/2
    -- Keep some of the dragged edge in contact, even at a corner.
    along=math.max(12-(v and h or w),math.min((v and th or tw)-12,along))
    local span=v and th-h or tw-w
    local alignment,off="Start",along
    for n,name in ipairs(alignments) do
        local delta=along-(n-1)*span/2
        if math.abs(delta)<math.abs(off) or (math.abs(delta)==math.abs(off) and d.align==name) then
            alignment,off=name,delta
        end
    end
    local offset=math.abs(off)*f:GetScale()<=7 and 0 or math.floor(off+.5)
    along=along+offset-off
    local sx,sy
    if v then
        sx=tx+(side=="Right" and 1 or -1)*((tw+w)/2+d.gap)
        sy=ty-along
    else
        sx=tx+(w-tw)/2+along
        sy=ty+(side=="Top" and h+d.gap or -th-d.gap)
    end
    return sx,sy,{parent=id,side=side,align=alignment,offset=offset,gap=d.gap}
end

-- Capture the whole footprint before StartMoving changes the root anchor.
-- A group taller than the screen can still be placed by its main panel.
local function footprint(i,f,cfg,frames)
    local x,y=L.coordinates(f)
    local left,right,top,bottom=-f:GetWidth()/2,f:GetWidth()/2,0,-f:GetHeight()
    local linked=false
    for id,child in ipairs(frames) do
        if id~=i and child:IsShown() and follows(id,i,cfg,frames) then
            linked=true
            if L.draft then child.groupOutline:Show() end
            local cx,cy=L.coordinates(child)
            left=math.min(left,cx-x-child:GetWidth()/2)
            right=math.max(right,cx-x+child:GetWidth()/2)
            top=math.max(top,cy-y)
            bottom=math.min(bottom,cy-y-child:GetHeight())
        end
    end
    if not linked then return end
    local w,h=UIParent:GetWidth()/(2*f:GetScale()),UIParent:GetHeight()/(2*f:GetScale())
    return {xmin=-w-left,xmax=w-right,ymin=-h-bottom,ymax=h-top}
end
local function destination(f)
    local x,y=L.coordinates(f)
    local drag=L.moving
    local cfg=drag.cfg
    if drag.linked then
        if drag.solo then return x,y end
        local sx,sy,d=slide(drag.index,cfg,drag.frames,x,y)
        if d then return sx,sy,d end
        return x,y
    end
    if not drag.bounds and (drag.solo or not cfg.snapGrid) then return x,y end
    local scale=f:GetScale()
    local w,h=f:GetWidth(),f:GetHeight()
    local sx,sy=x,y
    if cfg.snapGrid and not drag.solo then
        -- Saved positions use top center. Snap the visible top left in UIParent units.
        local halfW,halfH=UIParent:GetWidth()/2,UIParent:GetHeight()/2
        local b=drag.bounds
        local xmin,xmax,ymin,ymax=-halfW,halfW-w*scale,h*scale-halfH,halfH
        if b and b.xmin<=b.xmax then xmin,xmax=(b.xmin-w/2)*scale,(b.xmax-w/2)*scale end
        if b and b.ymin<=b.ymax then ymin,ymax=b.ymin*scale,b.ymax*scale end
        sx=gridLine((x-w/2)*scale,xmin,xmax)/scale+w/2
        sy=gridLine(y*scale,ymin,ymax)/scale
    end
    local b=drag.bounds
    if b then
        if b.xmin<=b.xmax then sx=math.max(b.xmin,math.min(b.xmax,sx)) end
        if b.ymin<=b.ymax then sy=math.max(b.ymin,math.min(b.ymax,sy)) end
    end
    return clamp(f,sx,sy)
end

local function dashed(ui,w,h)
    for x=0,w-1,12 do
        local len=math.min(7,w-x)
        ui:art("Strip",x,0,len,2,"mint")
        ui:art("Strip",x,h-2,len,2,"mint")
    end
    for y=0,h-1,12 do
        local len=math.min(7,h-y)
        ui:art("Strip",0,y,2,len,"mint")
        ui:art("Strip",w-2,y,2,len,"mint")
    end
end
local function guide(f)
    local x,y,d=destination(f)
    local frame=L.guide
    frame:ClearAllPoints()
    frame:SetPoint("TOP",UIParent,"CENTER",x,y)
    local caption=d and (d.side.."  •  Gap "..d.gap.."  •  Offset "..d.offset)
        or L.moving.linked and "Release to detach" or ""
    if frame.caption~=caption then
        frame.caption=caption
        local ui=frame.ui
        local w,h=f:GetWidth(),f:GetHeight()
        ui:begin()
        dashed(ui,w,h)
        if caption~="" then
            local top=math.min(5,(h-24)/2)
            ui:card(w/2-104,top,208,24,"dark")
            ui:label(w/2-104,top,208,24,caption,12,"mint","CENTER")
        end
        if d then
            local edge=opposite[d.side]
            local gap=d.gap
            if vertical(edge) then ui:art("Strip",edge=="Left" and -gap or w+gap,0,2,h,"mint")
            else ui:art("Strip",0,edge=="Top" and -gap or h+gap,w,2,"mint") end
        end
        ui:finish()
    end
end

local function stopResize()
    if not L.resizing then return end
    L.resizing:SetScript("OnUpdate",nil)
    L.resizing=nil
end

local function resizeHandle(f,i)
    local grip=CreateFrame("Button",nil,f)
    f.grip=grip
    grip:SetPoint("BOTTOMRIGHT")
    grip:SetSize(20,20)
    grip:SetFrameLevel(f:GetFrameLevel()+5)
    grip:RegisterForDrag("LeftButton")
    for n=1,3 do
        local bar=grip:CreateTexture(nil,"OVERLAY")
        bar:SetPoint("BOTTOMRIGHT",-3,-3-(n-1)*4)
        bar:SetSize(18-n*4,2)
        bar:SetColorTexture(.38,.9,.78,1)
    end
    grip:SetScript("OnDragStart",function()
        if not L.draft or L.moving or not free(i) then return end
        finishInput(true)
        L.selected=i
        L.refresh()
        local startX,startY=GetCursorPosition()
        local scale,uiScale=f:GetScale(),UIParent:GetEffectiveScale()
        local x,y=L.coordinates(f)
        local w,h=f:GetWidth(),f:GetHeight()
        local left,top=(x-w/2)*scale,y*scale
        local p=panels[i]
        L.resizing=grip
        grip:SetScript("OnUpdate",function()
            local cx,cy=GetCursorPosition()
            local delta=((cx-startX)*w+(startY-cy)*h)/(uiScale*(w*w+h*h))
            local nextScale=panelScale((scale+delta)*100)
            if nextScale==L.scale(i,L.draft) then return end
            L.draft[p.scale]=nextScale
            L.draft[p.x],L.draft[p.y]=left/nextScale+w/2,top/nextScale
            L.place(f,i,L.draft,L.frames[1])
            scaleFollowers(i,nextScale)
            controls()
        end)
    end)
    grip:SetScript("OnDragStop",stopResize)
    grip:SetScript("OnHide",function() if L.resizing==grip then stopResize() end end)
    grip:Show()
end

local function interaction(f,i)
    -- Show the movement hint on the panel without replacing WoW's cursor.
    local move=f:CreateTexture(nil,"OVERLAY")
    move:SetTexture(media.."MoveCursor.tga")
    move:SetSize(16,16)
    move:SetPoint("BOTTOMRIGHT",f,"TOPRIGHT",-2,2)
    move:Hide()
    local function leave()
        move:Hide()
    end
    f:SetScript("OnEnter",function()
        if not L.draft then return end
        move:Show()
    end)
    f:SetScript("OnLeave",leave)
    f:SetScript("OnHide",leave)
    f:SetScript("OnMouseDown",function()
        if finishInput(true) then L.refresh() end
        if L.selected~=i then L.selected=i; L.refresh() end
    end)
end

local function endDrag(save)
    local drag=L.moving
    if not drag then return end
    local i,cfg=drag.index,drag.cfg
    local f,p=drag.frames[i],panels[i]
    f:SetScript("OnUpdate",nil)
    f:StopMovingOrSizing()
    if not L.draft then f:SetUserPlaced(false) end
    L.guide:Hide()
    if L.draft then
        for _,sample in ipairs(L.frames) do sample.groupOutline:Hide() end
    end
    if save and not P.read(InCombatLockdown) then
        local x,y,d=destination(f)
        if d then
            cfg[p.dock]=d
        else
            if drag.linked then
                local ratio=f:GetScale()/L.scale(i,cfg)
                if i==2 then cfg.callAttached=false else cfg.worldFree=true end
                x,y=x*ratio,y*ratio
            end
            cfg[p.x],cfg[p.y]=x,y
        end
    end
    L.moving=nil
    if L.draft then
        if save then L.refresh() end
    else
        -- Re-anchor the group and bind secure click targets at the final position.
        P.place()
        P.render()
    end
end

local function dragHandle(handle,i,frames)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart",function(_,button)
        if L.moving or L.resizing or (button and button~="LeftButton") then return end
        if frames==L.frames then
            if not L.draft then return end
        elseif L.draft or not P.read(IsAltKeyDown) or P.read(InCombatLockdown) then return end
        local f,cfg=frames[i],L.draft or P.cfg
        local id=parent(i,cfg)
        -- A hidden parent leaves its child at its independent position.
        local linked=id and frames[id]:IsShown()
        local solo=P.read(IsShiftKeyDown)
        L.moving={index=i,frames=frames,cfg=cfg,linked=linked,solo=solo,
            bounds=footprint(i,f,cfg,frames)}
        P.actions.note((L.draft and "Edit HUD drag " or "Alt drag ")..panels[i].name)
        f:StartMoving()
        if linked or (not solo and cfg.snapGrid) then
            local frame=L.guide
            frame.caption=nil
            frame:SetScale(f:GetScale())
            frame:SetSize(f:GetWidth(),f:GetHeight())
            guide(f)
            frame:Show()
            f:SetScript("OnUpdate",guide)
        end
    end)
    handle:SetScript("OnDragStop",function()
        if L.moving and L.moving.index==i and L.moving.frames==frames then endDrag(true) end
    end)
end

-- Intercept drags over rows and secure buttons only while Alt is held out of combat.
local function liveHandles()
    local frames={P.hud,P.announcementPanel,P.world.panel}
    for i,f in ipairs(frames) do
        f:SetMovable(true)
        local handle=CreateFrame("Frame",nil,f)
        f.altDrag=handle
        handle:SetAllPoints(f)
        P.UI.hudLayer(handle,6)
        handle:EnableMouse(true)
        dragHandle(handle,i,frames)
        handle:SetScript("OnHide",function()
            if not L.draft and L.moving and L.moving.index==i then endDrag(false) end
        end)
    end
    local function update(_,event)
        local locked=event=="PLAYER_REGEN_DISABLED" or P.read(InCombatLockdown)
        local enabled=not locked and P.read(IsAltKeyDown)
        if not enabled and not L.draft then endDrag(not locked) end
        for _,f in ipairs(frames) do
            if enabled then f.altDrag:Show() else f.altDrag:Hide() end
        end
    end
    local listener=frames[1].altDrag
    listener:RegisterEvent("MODIFIER_STATE_CHANGED")
    listener:RegisterEvent("PLAYER_REGEN_DISABLED")
    listener:RegisterEvent("PLAYER_REGEN_ENABLED")
    listener:RegisterEvent("PLAYER_ENTERING_WORLD")
    listener:SetScript("OnEvent",update)
    update()
end

local function mover(f,i)
    f.ui=P.UI.canvas(f,true)
    f.ui.readOnly=true
    f.ui.hit=function() end
    f:SetFrameStrata("DIALOG")
    local border=CreateFrame("Frame",nil,f)
    border:SetAllPoints(f)
    border:Hide()
    f.groupOutline=border
    local ui=P.UI.canvas(border,true)
    border:SetScript("OnShow",function()
        ui:begin()
        outline(ui,0,0,f:GetWidth(),f:GetHeight(),"mint")
        ui:finish()
    end)
    resizeHandle(f,i)
    interaction(f,i)
    dragHandle(f,i,L.frames)
    f:Hide()
end

function L.setup(panel,drawHUD,drawCalls,openTeams)
    L.drawHUD,L.drawCalls,L.openTeams=drawHUD,drawCalls,openTeams
    local f=panel("ForeverPvPLayout",P.studio.editorWidth,P.studio.editorHeight)
    L.window=f
    f.filterMenu=false
    -- Keep the tabs stationary when linked panels shorten the editor.
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local x,y=L.coordinates(self)
        self:ClearAllPoints()
        self:SetPoint("TOP",UIParent,"CENTER",x,y)
    end)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    local input=CreateFrame("EditBox",nil,f)
    L.input=input
    input:SetAutoFocus(false)
    input:SetSize(70,32)
    input:SetFrameLevel(f:GetFrameLevel()+5)
    input:SetFontObject(GameFontHighlight)
    input:SetJustifyH("CENTER")
    input:SetMaxLetters(12)
    local backdrop=input:CreateTexture(nil,"BACKGROUND")
    backdrop:SetAllPoints()
    backdrop:SetColorTexture(.09,.24,.28,1)
    input:SetScript("OnEnterPressed",function() finishInput(true); L.refresh() end)
    input:SetScript("OnEscapePressed",function() finishInput(false) end)
    input:SetScript("OnTabPressed",function() finishInput(true); L.refresh() end)
    input:SetScript("OnEditFocusLost",function()
        if L.editKey then finishInput(true); L.refresh() end
    end)
    input:Hide()
    f.ui=P.UI.canvas(f)
    f:Hide()
    f:SetScript("OnHide",function() if L.draft then L.close(false) end end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent",function() if L.draft then L.close(false,true) end end)
    f:SetScript("OnMouseDown",function() if finishInput(true) then L.refresh() end end)
    L.grid=CreateFrame("Frame",nil,UIParent)
    L.grid:SetAllPoints(UIParent)
    L.grid:SetFrameStrata("HIGH")
    L.grid.ui=P.UI.canvas(L.grid,true)
    L.grid:Hide()
    L.guide=CreateFrame("Frame",nil,UIParent)
    L.guide:SetFrameStrata("FULLSCREEN")
    L.guide.ui=P.UI.canvas(L.guide,true)
    L.guide:Hide()
    L.frames={}
    for i=1,#panels do
        local sample=panel(nil,1,1)
        mover(sample,i)
        L.frames[i]=sample
    end
    liveHandles()
end

function L.open(i)
    if P.read(InCombatLockdown) then print("PvP Arsenal • "..P.L("Edit the HUD after combat.")); return end
    if L.draft then return end
    endDrag(false)
    L.returnToWindow=P.window:IsShown()
    L.returnToTeams=P.teams and P.teams:IsShown()
    L.returnToCopy=P.copy and P.copy:IsShown()
    if L.returnToTeams then P.teams:Hide() end
    if L.returnToCopy then P.copy:Hide() end
    L.live=P.d.live
    L.draft={}
    copyLayout(P.cfg,L.draft)
    for _,key in ipairs({"scale","hidden","showReputation","hideExalted","reputationMaps","showAnnouncements",
        "nearby","worldRows","onlyKos"}) do
        L.draft[key]=P.cfg[key]
    end
    -- The retired Panels mode takes precedence in older mixed saves.
    L.draft.snapGrid=P.cfg.snapGrid==true and not P.cfg.snapPanels
    L.map,L.state=1,L.views[L.viewFor(maps[1][2])]
    L.selected=i or 1
    P.window:Hide()
    P.world.menu:Hide()
    P.world.clearTargets()
    O.beginCalls()
    O.endCalls()
    P.hud:Hide()
    P.announcementPanel:Hide()
    P.world.panel:Hide()
    L.window:ClearAllPoints()
    local w,h=P.studio.editorWidth,P.studio.editorHeight
    local scale=math.min(1,(UIParent:GetHeight()-16)/math.max(520,h),(UIParent:GetWidth()-16)/w)
    if L.draft.hudCentered and not L.draft.x then
        -- Leave the new player's centered stack visible beside the editor.
        local room=(UIParent:GetWidth()-L.width(1,L.draft)*L.scale(1,L.draft))/2-20
        scale=math.min(scale,math.max(.65,room/w))
        L.window:SetPoint("LEFT",UIParent,"LEFT",8,0)
    else
        L.window:SetPoint("TOP",UIParent,"CENTER",0,h/2)
    end
    L.window:SetScale(scale)
    updateGrid(L.draft)
    L.window:Show()
    L.refresh()
end

function L.close(save,stayClosed)
    if not L.draft then return end
    stopResize()
    finishInput(save)
    endDrag(false)
    if save and not P.read(InCombatLockdown) then
        copyLayout(L.draft,P.cfg)
        P.cfg.showGrid,P.cfg.snapPanels=nil,nil
        P.place()
    end
    L.draft,L.match,L.live,L.alertSample=nil,nil,nil,nil
    if P.copy then P.copy:Hide() end
    if L.window.filterMenu then L.window.filterMenu:Hide() end
    L.window:Hide()
    L.grid:Hide()
    for _,f in ipairs(L.frames) do f:Hide() end
    if not stayClosed then
        if L.returnToWindow then P.window:Show(); P.refresh() end
        if L.returnToTeams and P.d.live and not P.d.live.result then L.openTeams() end
        if L.returnToCopy then P.copy:Show() end
    end
    P.render()
end
