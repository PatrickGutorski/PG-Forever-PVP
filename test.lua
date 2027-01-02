if ...~="design-tests" then
    assert(loadfile("test-tutorial.lua"))()
    assert(loadfile("test-session.lua"))()
    assert(loadfile("test-blocked.lua"))()
end
local P={}
local noop=function() end
local widget={}
widget.__index=function(t,k) return widget[k] or noop end
function CreateFrame(kind,name)
    local f=setmetatable({name=name or "",scripts={}},widget)
    if kind=="Slider" then
        function f:SetMinMaxValues(low,high) self.min,self.max=low,high end
        function f:SetValueStep(step) self.step=step end
        function f:SetThumbTexture(texture) self.thumb=texture end
        function f:SetValue(value)
            self.value=math.min(self.max,math.max(self.min,value))
            if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,self.value) end
        end
    end
    return f
end
function widget:CreateTexture()
    local t=CreateFrame()
    if self.template=="SecureHandlerClickTemplate" or self.name=="ForeverPvPMinimapButton" then
        self.textures=rawget(self,"textures") or {}
        table.insert(self.textures,t)
    end
    return t
end
widget.CreateFontString=widget.CreateTexture
function CreateColor(r,g,b,a) return {r,g,b,a} end
function widget:SetScript(k,v) self.scripts[k]=v; if k=="OnEvent" and not _G.event then _G.event=function(...) v(self,...) end end end
local buttons={}
function widget:SetText(t) self.text=t; buttons[t]=self end
function widget:SetFormattedText(format,value)
    self:SetText(string.format(format,value))
    if issecretvalue(value) then self.displayOnly=true end
end
function widget:IsTruncated()
    assert(not rawget(self,"displayOnly"),"Measured a display-only scoreboard label")
    return false
end
function widget:GetTextColor() return unpack(self.textColor) end
function widget:SetTextColor(r,g,b,a) self.textColor={r,g,b,a or 1}; self.rgb=string.format("%02x%02x%02x",r*255,g*255,b*255) end
function widget:GetText() return self.text end
function widget:GetStringWidth() return #self.text*7 end
function widget:SetJustifyH(align) self.align=align end
function widget:Show() self.visible=true end
function widget:Hide() self.visible=false end
function widget:IsShown() return self.visible==true end
function widget:SetPoint(point,x,y,dx,dy)
    self.x=x; self.y=y
    if (point=="TOP" or point=="CENTER") and y=="CENTER" then self.cx,self.top=dx,dy
    else self.cx,self.top=nil,nil end
end
function widget:SetClampedToScreen(value) self.clamped=value end
function widget:SetFrameStrata(strata) self.strata=strata end
function widget:SetFrameLevel(level) self.frameLevel=level end
function widget:GetFrameLevel() return rawget(self,"frameLevel") or 1 end
function widget:GetScale() return self.scale end
function widget:GetCenter() return rawget(self,"cx") and self.cx+600/self.scale or 800 end
function widget:GetTop() return rawget(self,"top") and self.top+400/self.scale or 600 end
function widget:SetDrawLayer(layer,order) self.drawOrder=order end
function widget:SetVertexColor(r,g,b) self.tint=string.format("%02x%02x%02x",r*255,g*255,b*255) end
function widget:SetAlpha(alpha) self.alpha=alpha end
function widget:SetTexture(path) self.texturePath,self.texture=path,path end
function widget:SetSize(w,h) self.width=w; self.height=h end
function widget:SetFont(path,size) self.font=size; self.fontPath=path end
function widget:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
function widget:SetHeight(h) self.h=h end
function widget:SetWidth(w) self.width=w end
function widget:SetScale(scale) self.scale=scale end
UIParent=CreateFrame()
function UIParent:GetWidth() return 1200 end
function UIParent:GetHeight() return 800 end
Minimap=CreateFrame()
GameTooltip=CreateFrame()
function Minimap:GetFrameLevel() return 2 end
function Minimap:GetWidth() return 160 end
Minimap.GetHeight=Minimap.GetWidth
function Minimap:GetCenter() return 100,100 end
function Minimap:GetEffectiveScale() return 1 end
function GetCursorPosition() return 100,180 end
UISpecialFrames={}
SlashCmdList={}
C_Timer={NewTicker=noop,After=function(_,fn) fn() end}
local now=1700000000
time=function(d) return d and os.time(d) or now end
date=os.date
local function const(v) return function() return v end end
UnitName=const("Player")
UnitGUID=const("ID")
GetRealmName=const("Realm")
UnitLevel=const(60)
UnitFactionGroup=const("Alliance")
GetNumGroupMembers=const(0)
GetRealZoneText=const("Zone")
C_Map={GetBestMapForUnit=const(123)}
C_AreaPoiInfo={GetAreaPOIForMap=const({5}),GetAreaPOIInfo=const({name="Farm",atlasName="test-horde"})}
GetNumBattlefieldScores=const(1)
local bg=false
GetInstanceInfo=function() return "Warsong Gulch",bg and "pvp" or "none",nil,nil,nil,nil,nil,489 end
local points=15
C_CurrencyInfo={GetCurrencyInfo=function(id) return {quantity=id==1792 and points or 1} end}
local secret={}
issecretvalue=function(x) return x==secret end
local row={guid="ID",faction=1,honorGained=secret,damageDone=secret,name="Player"}
C_PvP={GetScoreInfoByPlayerGuid=const(row),GetScoreInfo=function(i) if i==1 then return row end end}
C_Item={}
local addon="PGPvPArsenal"
for file in io.lines(addon.."/"..addon..".toc") do
    if file:match("^## Title:") then assert(file=="## Title: PvP Arsenal") end
    if file:match("^## SavedVariables:") then assert(file=="## SavedVariables: ForeverPvPDB") end
    file=file:gsub("\\","/")
    if file:match("%.lua$") then assert(loadfile(addon.."/"..file))(addon,P) end
end
-- Check the actual text rectangles emitted by each page and HUD state.
-- The mock cannot measure the glyph widths of fonts in the game client.
do
    local finish=P.UI.finish
    function P.UI:finish()
        finish(self)
        local f=self.frame
        -- Catch new dashboard panels that bypass UI:card and stretch a mask directly.
        if P.window and self==P.window.ui then
            local textures=self.pools.tex or {}
            for i=1,textures.used or 0 do
                local t=textures[i]
                local style=t.width>=64 and t.height>=64 and tostring(t.texturePath):match("(%w+)%.tga$")
                if style=="Tile" or style=="Card" or style=="Strip" then
                    local l,r,top,bottom=unpack(t.uv)
                    assert((l>0 and r<1) or (top>0 and bottom<1),
                        "Stretched dashboard corners at "..t.x..","..(-t.y)..". Use UI:card")
                end
            end
        end
        local pool=self.pools.text or {}
        for i=1,pool.used or 0 do
            local t=pool[i]
            assert(t.width>0 and t.height>=t.font, "Invalid label size: "..t.text)
            if type(f.width)=="number" then
                -- HUD height is assigned after the canvas finishes.
                assert(t.x>=0 and t.x+t.width<=f.width and t.y<=0 and
                    (f==P.hud or f==P.announcementPanel or -t.y+t.height<=f.height), "Label outside panel: "..t.text)
            end
            for j=1,i-1 do
                local u=pool[j]
                if t.text~="" and u.text~="" and t.x<u.x+u.width and u.x<t.x+t.width
                    and t.y>u.y-u.height and u.y>t.y-t.height then
                    error(f.name.." overlapping labels: "..t.text.." / "..u.text)
                end
            end
        end
    end
end
UnitNameUnmodified=const("Player Example")
-- Reuse the client mocks and text bounds checks before PLAYER_LOGIN.
if ...=="design-tests" then return P end
do
    local active={matches={},favorites={},log={{kind="Honor"}}}
    local match={map="Arathi Basin",events={{text="Flag returned"}}}
    local alt={matches={match},encounters={{result="Victory"}},ledger={{kind="honor"}},log={{kind="Death"}}}
    local oldSettings={design="original",lock=true,callLock=false,separateAnnouncements=true,
        worldHealth=true,teamByClass=true,teamHeadings=true,scale=1,bgView=2,unknownPreference=17}
    ForeverPvPDB={version=1,characters={["Player-Realm"]=active,Alt=alt},settings=oldSettings}
    local post,poll
    local oldTicker=C_Timer.NewTicker
    C_Timer.NewTicker=function(delay,fn) if delay==.2 then poll=fn end end
    Enum={TooltipDataType={Item=0}}
    TooltipDataProcessor={AddTooltipPostCall=function(kind,fn) assert(kind==0); post=fn end}
    hooksecurefunc=function(name) error("Unexpected Blizzard hook "..name) end
    ContainerFrame_GenerateFrame,MerchantFrame_UpdateMerchantInfo,MerchantFrame_UpdateBuybackInfo=noop,noop,noop
    -- A protected event can trigger Blizzard's popup even inside pcall.
    -- Record attempts outside the call so a swallowed error cannot pass.
    local registered={}
    function widget:RegisterEvent(name) registered[name]=true end
    event("PLAYER_LOGIN")
    assert(not P.start and not P.earned and not P.earnedRP and P.d.honor==points)
    assert(P.cfg.design==nil and P.window.width==P.studio.width)
    for _,key in ipairs({"lock","callLock","separateAnnouncements","worldHealth","teamByClass"}) do
        assert(P.cfg[key]==nil,key)
    end
    assert(P.cfg.unknownPreference==17 and P.cfg.scale==1 and P.cfg.bgView==2 and P.cfg.teamHeadings)
    P.cfg.scale,P.cfg.bgView,P.cfg.teamHeadings=nil,nil,nil
    widget.RegisterEvent=nil
    assert(registered.NAME_PLATE_UNIT_ADDED and registered.CHAT_MSG_PING)
    assert(not registered.UNIT_PING_PIN_ADDED and not registered.UNIT_PING_PIN_REMOVED)
    C_Timer.NewTicker=oldTicker
    P.testIndicators={post=post,poll=poll}
    local output,previous={},print
    print=function(line) output[#output+1]=line end
    event("ADDON_ACTION_BLOCKED","Other","TestAction")
    event("ADDON_ACTION_FORBIDDEN",addon,"TestAction")
    event("ADDON_ACTION_FORBIDDEN",addon,"TestAction")
    print=previous
    assert(#output==1 and output[1]:find("TestAction"))
    Enum,TooltipDataProcessor,hooksecurefunc=nil,nil,nil
    ContainerFrame_GenerateFrame,MerchantFrame_UpdateMerchantInfo,MerchantFrame_UpdateBuybackInfo=nil,nil,nil
    assert(P.d==active and active.log==nil and P.analytics.log==nil)
    assert(P.db.characters.Alt==alt and alt.log==nil)
    assert(alt.matches[1]==match and match.events[1].text=="Flag returned")
    assert(alt.encounters[1].result=="Victory" and alt.ledger[1].kind=="honor")
    P.db.characters.Alt=nil
end
event("CHAT_MSG_COMBAT_HONOR_GAIN","Honor gained")
event("DUEL_INBOUNDS")
assert(P.duel==now)
event("DUEL_FINISHED")
assert(not P.duel and P.d.log==nil)
assert(P.d.displayName=="Player Example" and P.key=="Player-Realm")
assert(SLASH_FOREVERPVPCONTROL1=="/pvpa" and SLASH_FOREVERPVPCONTROL2==nil)
local cmd=SlashCmdList.FOREVERPVPCONTROL
function P.checkPanelIcon(frame,index)
    if index~=1 then
        local count=frame.ui.pools.text[2]
        assert(count.x+count.width==frame.width-P.UI.hud.inset and count.align=="RIGHT")
        local rows=0
        for _,t in ipairs(frame.ui.pools.tex) do
            if t.visible and t.height==26 and t.width==frame.width-12 and t.drawOrder==-5 then
                assert(t.x==6 and -t.y==32+rows*30)
                assert(t.tint==P.UI.palette.active:lower() or t.tint==(rows%2==0 and "1a202e" or "0c101a"))
                rows=rows+1
            end
        end
        assert(rows>0)
    end
    for _,tex in ipairs(frame.ui.pools.tex) do
        if tex.visible and type(tex.texturePath)=="string" and tex.texturePath:find(P.UI.panelIcons[index]..".tga",1,true) then
            local title=index==1 and frame.ui.pools.text[1] or buttons[index==2 and "Battle Alerts" or "Threat Tracker"]
            assert(title.font==14 and title.height==28)
            assert(math.abs((tex.y-tex.height/2)-(title.y-title.height/2))<.01)
            return
        end
    end
    error("Missing live panel icon "..P.UI.panelIcons[index])
end
-- Texture padding differs between native map markers and addon artwork.
function P.centeredHudIcon(x,y,w,h)
    for _,icon in ipairs(P.hud.ui.pools.tex) do
        if icon.visible and icon.drawOrder==1 and icon.width==icon.height and icon.width<=w and icon.height<=h
            and math.abs(icon.x+icon.width/2-(x+w/2))<.01
            and math.abs(icon.y-icon.height/2-(y-h/2))<.01 then return icon end
    end
    error("Missing centered HUD icon at "..x..", "..y)
end
-- Exercise the live renderer with simulated matches, never a shipping test command.
local function fixture(code)
    local maps={ab={"Arathi Basin","1240 / 980"},di={"Darkspear Islands"},av={"Alterac Valley"},wsg={"Warsong Gulch","2 / 1"}}
    local map=maps[code]
    local m={map=map[1],bars=map[2],events={},duration=812,instance=select(8,GetInstanceInfo())}
    P.objectives.preview(m,code=="di")
    P.objectives.previewAnnouncements(m)
    P.d.live,P.view=m,2
    P.render()
end
local b=P.minimap
assert(b.textures[4].texturePath:find("BattleHUD.tga",1,true))
b.scripts.OnClick(b,"LeftButton")
assert(P.window:IsShown())
b.scripts.OnClick(b,"LeftButton")
assert(not P.window:IsShown())
local function toggleUI() b.scripts.OnClick(b,"RightButton") end
toggleUI()
P.render()
assert(not P.window:IsShown() and not P.hud:IsShown() and b:IsShown())
toggleUI()
assert(P.hud:IsShown() and not P.window:IsShown())
P.checkPanelIcon(P.hud,1)
cmd("hud")
toggleUI()
toggleUI()
assert(P.cfg.hidden and not P.hud:IsShown())
cmd("hud")
cmd("settings")
do
    local draw=P.studio.draw
    function P.studio.draw(c,v) P.model=v; draw(c,v) end
    P.refresh()
    function P.setting(label,button)
        for _,option in ipairs(P.model.options) do
            if option.label==label then return option.change(button or "LeftButton") end
        end
        error("Missing Studio option "..label)
    end
    P.pressEditor=assert(loadfile("test-layout.lua"))(P,cmd)
    do
        local class=P.d.classToken
        assert(P.cfg.buffReminder==nil)
        for _,token in ipairs({"PRIEST","DRUID","MAGE","PALADIN","ROGUE","WARRIOR","HUNTER","WARLOCK","SHAMAN"}) do
            P.d.classToken=token
            local default=token=="PRIEST" or token=="DRUID" or token=="MAGE" or token=="PALADIN"
            P.model.settings(2)
            for _,r in ipairs(P.model.options) do
                if r.label=="Missing buff reminder" then assert(r.on==default) end
                if r.label=="Buff reminder time" then assert((r.change~=nil)==default) end
            end
            assert(P.buffReminderEnabled()==default and P.cfg.buffReminder==nil)
            P.setting("Missing buff reminder")
            assert(P.buffReminderEnabled()~=default and P.cfg.buffReminder==not default)
            P.cfg.buffReminder=nil
        end
        P.d.classToken=class
    end
    P.model.settings(2)
    assert(P.objectives.alertRows()==5 and P.objectives.alertDuration()==10)
    P.setting("Visible alerts","RightButton")
    assert(P.objectives.alertRows()==4)
    P.setting("Visible alerts")
    P.setting("Alert duration","RightButton")
    assert(P.objectives.alertDuration()==5)
    P.setting("Alert duration")
    assert(not P.cfg.buffReminder)
    P.setting("Missing buff reminder")
    assert(P.cfg.buffReminder and P.buffSeconds()==0)
    for _,seconds in ipairs({5,10,15,20,25,30,0}) do
        P.setting("Buff reminder time")
        assert(P.buffSeconds()==seconds)
    end
    P.setting("Buff reminder time","RightButton")
    assert(P.buffSeconds()==30)
    P.setting("Buff reminder time")
    assert(P.buffSeconds()==0)
    P.setting("Missing buff reminder")
    assert(not P.cfg.buffReminder)
    P.setting("Mouse-only wheel")
    P.setting("Hide when empty")
    assert(P.cfg.wheelMouseOnly and P.cfg.alertHideEmpty)
    P.setting("Mouse-only wheel")
    P.setting("Hide when empty")
    P.model.settings(7)
    do
        local post,poll=P.testIndicators.post,P.testIndicators.poll
        local function tooltip(id)
            local lines={}
            GameTooltip.AddLine=function(_,line) lines[#lines+1]=line end
            post(GameTooltip,{id=id})
            GameTooltip.AddLine=nil
            return table.concat(lines," ")
        end
        local function button(slot)
            local b=CreateFrame()
            b.icons={}
            function b:CreateTexture()
                local texture=CreateFrame()
                self.icons[#self.icons+1]=texture
                return texture
            end
            b.GetID=const(slot)
            b.GetBagID=const(0)
            b:Show()
            return b
        end
        local bag,slot=CreateFrame(),button(3)
        bag:Show()
        function bag:EnumerateValidItems() return ipairs({slot}) end
        ContainerFrameUtil_EnumerateContainerFrames=function() return ipairs({bag}) end
        local id=273406
        C_Container={GetContainerItemID=function(b,i) assert(b==0 and i==3); return id end}
        MerchantFrame,MerchantItem1ItemButton=CreateFrame(),button(11)
        MerchantFrame.selectedTab=1
        MerchantFrame:Show()
        GetMerchantItemID=function(index) assert(index==11); return id end
        local merchant=MerchantItem1ItemButton.icons
        P.d.favorites={id}
        P.itemIndicators.refresh()
        assert(tooltip(id):find("Balance") and tooltip(id):find("Requires PvP rank") and tooltip(id):find("Favorite"))
        assert(tooltip(273414):find("Restoration %(Healing%)") and not tooltip(273414):find("Favorite"))
        assert(tooltip(999999)=="" and tooltip(secret)=="")
        for _,icons in ipairs({slot.icons,merchant}) do
            assert(icons[1].visible and icons[1].texturePath:find("RaidTargetingIcon_1"))
            assert(icons[2].visible and icons[2].texturePath:find("StarFall"))
        end
        local function toggleIndicators()
            P.setting("PvP item indicators")
        end
        toggleIndicators()
        assert(P.cfg.itemIndicators==false and tooltip(id)=="")
        assert(not slot.icons[1].visible and not slot.icons[2].visible and not merchant[1].visible)
        toggleIndicators()
        assert(slot.icons[1].visible and merchant[2].visible)
        P.d.favorites={}
        P.itemIndicators.refresh()
        assert(not merchant[1].visible and merchant[2].visible and not tooltip(id):find("Favorite"))
        id=273414
        MerchantFrame.page=3
        InCombatLockdown=const(true)
        poll()
        assert(merchant[2].texturePath:find("StarFall"))
        InCombatLockdown=nil
        poll()
        assert(merchant[2].texturePath:find("HealingTouch") and #merchant==2)
        MerchantFrame.selectedTab=2
        poll()
        assert(not merchant[2].visible)
        id=nil
        bag:Hide()
        poll()
        bag:Show()
        poll()
        assert(not slot.icons[1].visible and not slot.icons[2].visible)
        MerchantFrame,MerchantItem1ItemButton,GetMerchantItemID=nil,nil,nil
        C_Container,ContainerFrameUtil_EnumerateContainerFrames,P.testIndicators=nil,nil,nil
    end
    P.model.settings(1)
end
toggleUI()
assert(not P.window:IsShown())
toggleUI()
assert(P.window:IsShown() and buttons["Battle HUD"].visible)
cmd("")
b.scripts.OnDragStart(b)
b.scripts.OnUpdate()
b.scripts.OnDragStop(b)
assert(math.abs(P.cfg.minimapAngle-math.pi/2)<0.001 and not b.scripts.OnUpdate)
b:Hide()
cmd("minimap")
assert(b:IsShown() and P.cfg.minimapAngle==nil)
do
    local h,w=P.hud,P.world.panel
    local free=P.cfg.worldFree
    local rows=P.world.rows
    P.world.rows=function() return {{name="Scout",at=time(),class="ROGUE",level=60}} end
    P.render()
    toggleUI()
    P.world.draw()
    assert(not w:IsShown() and not h:IsShown())
    toggleUI()
    assert(w:IsShown() and h:IsShown())
    for _,separate in ipairs({true,false}) do
        P.cfg.worldFree=separate
        P.render()
        for _,f in ipairs({h,w,P.announcementPanel}) do
            assert(not rawget(f,"dragBar") and not f.scripts.OnDragStart and not f.scripts.OnDragStop)
        end
    end
    P.cfg.worldFree=free
    P.world.rows=rows
    P.render()
end
P.cfg.bgView=3
assert(P.hud.h==84)
do
    local team=P.d.team
    for side,sky in pairs({[0]="HordeSky",[1]="AllianceSky"}) do
        P.d.team=side
        P.render()
        assert(P.hud.ui.pools.tex[1].texturePath:find(sky..".tga",1,true))
    end
    P.d.team=team
    P.render()
end
do
    local bar=P.UI.bar
    local announcements=P.cfg.showAnnouncements
    P.cfg.showAnnouncements=false
    for _,scene in ipairs({"ab","av","di","wsg"}) do
        local checked,centers,scores=0,{},0
        function P.UI:bar(x,y,w,h,...)
            assert(h==2,scene.." objective bar height")
            if scores<2 then
                assert(w==162)
                scores=scores+1
            elseif scene~="av" and w>200 then
                local labels=self.pools.text
                local name,status=labels[labels.used-1],labels[labels.used]
                assert(name.x==x and status.x+status.width==x+w)
                assert(name.font==12 and status.font==12,scene)
                centers[x+w+6]=9-y
                checked=checked+1
            elseif scene=="av" and h==2 then
                assert(x==18 or x==200)
                centers[x+w+6]=9-y
                checked=checked+1
            end
            return bar(self,x,y,w,h,...)
        end
        fixture(scene)
        assert(scores==2 and checked>0,scene)
        P.checkPanelIcon(P.hud,1)
        if scene=="ab" or scene=="di" then
            assert(buttons.Estimate.font==12 and buttons.Estimate.height==26)
        end
        local stripes=0
        for _,tex in ipairs(P.hud.ui.pools.tex) do
            if tex.visible and tex.height==26 and tex.drawOrder==-5 and (tex.width==344 or tex.width==162) then
                assert(tex.x==12 or (tex.width==162 and tex.x==194),scene)
                assert(tex.x+tex.width==356 or tex.x+tex.width==174,scene)
                stripes=stripes+1
                if scene=="av" then
                    P.centeredHudIcon(tex.x+tex.width-tex.height,tex.y,tex.height,tex.height)
                else
                    local name=buttons[P.d.live.nodes[stripes].name]
                    P.centeredHudIcon(tex.x,tex.y,name.x-tex.x,tex.height)
                end
                local line=scene=="av" and stripes<=14 and (stripes-1)%7+1 or stripes
                if scene=="av" and stripes==15 then line=8 end
                assert(tex.tint==(line%2==1 and "1a202e" or "0c101a"),scene)
            end
        end
        assert(stripes==#P.d.live.nodes,scene)
        local scoreIcons=0
        for _,hit in ipairs(P.hud.ui.pools.hits) do
            if hit.visible and hit.width==22 and hit.height==23 then
                P.centeredHudIcon(hit.x,hit.y,hit.width,hit.height)
                scoreIcons=scoreIcons+1
            end
        end
        assert(scoreIcons>0,scene)
        local sweeps=P.hud.ui.pools.sweeps
        assert((sweeps and sweeps.used or 0)==(scene=="di" and 1 or 0))
        if scene=="di" then assert(sweeps[1].height==2) end
        if scene=="ab" then
            assert(buttons.Stables.rgb=="79bdff" and buttons.Farm.rgb=="ff879c")
            assert(buttons["Lumber Mill"].rgb=="ffffff")
        elseif scene=="wsg" then
            assert(buttons["Alliance flag"].rgb=="79bdff" and buttons["Horde flag"].rgb=="ff879c")
        elseif scene=="di" then
            assert(buttons["Shipwreck Cove"].rgb=="ff879c" and buttons.Camp.rgb=="79bdff")
            assert(buttons.Ruins.rgb=="ffffff" and buttons[P.d.live.nodes[5].name].rgb=="79bdff")
        end
        for x,center in pairs(centers) do
            local aligned=false
            for _,hit in ipairs(P.hud.ui.pools.hits) do
                if hit.visible and hit.x+hit.width==x+26 and hit.width>=162 and hit.height==26 and hit.y-13==center then aligned=true end
            end
            assert(aligned,"Announcement button must center on the entire objective row")
        end
        if scene=="di" then
            -- A stray carried state on a base must never trigger the flag animation.
            local nodes=P.d.live.nodes
            nodes[1].state,nodes[5].state="Carried","Home"
            P.UI.bar=bar
            P.render()
            assert(sweeps.used==0 and not sweeps[1]:IsShown())
        end
    end
    P.d.live=nil
    P.UI.bar=bar
    P.cfg.showAnnouncements=announcements
end
for _,c in ipairs({"live","gear","settings",""}) do cmd(c) end
assert(#P.d.matches==0 and P.d.tasks==nil)
do
    local status,ms="queued",65000
    GetBattlefieldStatus=function(i) if i==1 then return status,"Warsong Gulch"
        elseif i==2 then return status,"Arathi Basin" end
    end
    GetBattlefieldTimeWaited=function(i) if i==1 then return ms end end
    event("UPDATE_BATTLEFIELD_STATUS")
    for _,mode in ipairs({1,3}) do
        P.view=mode
        P.render()
        assert(P.hud.h==152)
        assert(buttons["Warsong Gulch"].x==40 and buttons["Arathi Basin"].x==40)
        assert(math.abs(buttons["Warsong Gulch"].y-buttons["Arathi Basin"].y)==30)
        for _,t in ipairs(P.hud.ui.pools.tex) do
            if t.visible and t.height==26 then assert(-t.y+t.height<=P.hud.h-6) end
        end
    end
    now=now+10
    status,ms="confirm",0
    event("UPDATE_BATTLEFIELD_STATUS")
    now=now+5
    event("UPDATE_BATTLEFIELD_STATUS")
    assert(P.queues[1].wait==75 and P.queues[2].wait==10)
    -- Accepting an invite or earning currency in the world does not start the session.
    points=points+10
    event("CURRENCY_DISPLAY_UPDATE")
    P.refresh()
    assert(P.d.honor==points and not P.start and not P.earned and not P.earnedRP)
    assert(not P.model.sessionStarted and not P.model.sessionHonorHour and not P.model.sessionRPHour)
    assert(P.analytics.summary(1).n==0)
    GetBattlefieldStatus,GetBattlefieldTimeWaited=nil,nil
    event("UPDATE_BATTLEFIELD_STATUS")
end
local function shown(text)
    for _,l in ipairs(P.hud.ui.pools.text) do
        if l.visible and l.text==text then return true end
    end
end
local function checkReputationStrip(rate,top)
    local found,divider,repRow,timeRow
    for _,h in ipairs(P.hud.ui.pools.hits) do
        if h.visible and type(h.tip)=="string" and h.tip:find(rate.." rep per hour",1,true) then found=true end
    end
    for _,t in ipairs(P.hud.ui.pools.tex) do
        if t.visible and t.width==368 then
            if t.height==20 and t.y==-top then repRow=true end
            if t.height==20 and t.y==-top-21 then timeRow=true end
            if t.height==2 and t.y==-top-41 then divider=true end
        end
    end
    assert(repRow and timeRow and found and divider and not shown(rate.."/h"))
end
C_Reputation={GetFactionDataByID=function(id)
    if id==890 then return C_Reputation.standing end
end,standing={name="Silverwing Sentinels",reaction=5,currentReactionThreshold=3000,
    nextReactionThreshold=9000,currentStanding=8950}}
bg=true
P.minimap:Hide()
event("PLAYER_ENTERING_WORLD")
assert(P.minimap:IsShown())
assert(P.start==now and P.d.live.gainSession==now and P.d.live.startHonor==points)
assert(P.earned==0 and P.earnedRP==0)
assert(P.d.live.markers[1].state=="Horde" and P.d.live.alliance==1)
assert(P.view==2 and P.d.live.damageDone==nil)
event("PLAYER_DEAD")
assert(P.d.live.observedDeaths==1 and P.d.log==nil)
assert(P.d.live.startRep==8950 and P.d.live.repGained==0)
now=now+120
do
    local rep=C_Reputation.standing
    rep.reaction,rep.currentReactionThreshold,rep.nextReactionThreshold,rep.currentStanding=6,9000,21000,9050
    P.cfg.showReputation=true
    P.tick()
    assert(P.d.live.repGained==100 and shown("+100 rep"))
    checkReputationStrip("3,000",54)
end
points=points+19
event("CURRENCY_DISPLAY_UPDATE")
P.refresh()
assert(P.model.sessionStarted and P.model.sessionHonorHour==570)
event("CHAT_MSG_BG_SYSTEM_ALLIANCE","Flag returned")
row.honorGained=19
event("PVP_MATCH_COMPLETE",1,120)
event("PVP_MATCH_COMPLETE",1,120)
P.tick()
local m=P.d.matches[1]
assert(m.wait==75)
assert(m.repGained==100 and P.analytics.summary(5).repGained==100)
C_Reputation.standing.currentStanding=9100
P.tick()
assert(m.repGained==150 and shown("+150 rep"))
checkReputationStrip("4,500",34)
do
    local mode=P.view
    for _,v in ipairs({1,3}) do
        P.view=v
        P.render()
        assert(shown("Result") and shown("Duration") and shown("Win") and shown("02:00"))
        assert(buttons.Result.y==-81 and buttons.Duration.y==buttons.Result.y)
        assert(buttons.Win.y==buttons.Result.y and buttons["02:00"].y==buttons.Duration.y)
        assert((not not shown("KB"))==(v==3))
        assert(P.hud.h==(v==1 and 115 or 175))
        for caption,tip in pairs({KB="Killing blows",HK="Honor kills include shared credit."}) do
            local found=false
            for _,hit in ipairs(P.hud.ui.pools.hits) do
                if hit.visible and hit.tip==tip then
                    assert(hit.y==buttons[caption].y and hit.height==26 and hit.width==112)
                    found=true
                end
            end
            assert(found==(v==3))
        end
    end
    P.view=mode
    P.render()
end
C_Reputation.standing.reaction=8
C_Reputation.standing.currentStanding=42999
P.tick()
assert(m.repGained==150 and not shown("+150 rep") and not shown("Maximum standing"))
assert(P.analytics.summary(5).byMap[m.map].repGained==150)
P.cfg.showReputation=false
P.render()
assert(not shown("+150 rep"))
do
    local stats=P.analytics.summary(5,{matches={m,{ended=now,map=m.map,wait=0}}})
    assert(stats.q==1 and stats.wait==75 and stats.byMap[m.map].q==1)
    local A=P.analytics
    local ab,wsg="Arathi Basin","Warsong Gulch"
    local late={map=ab,at=now-300,ended=now,duration=1800,wait=300,joinedLate=true,honorGained=100,rp=10,result="Win"}
    local r=A.summary(5,{matches={late,{map=wsg,ended=now,duration=300,wait=60,honorGained=50,rp=40,result="Loss"},
        {map=wsg,ended=now,duration=900,wait=540,honorGained=150,result="Win"},
        {map=wsg,ended=now,duration=60,rp=100,result="Win"},
        {map=ab,ended=now,duration=900,wait=60,rp=999,result="Partial"},
        {map=ab,ended=now,duration=1800,wait=200,joinedLate=true,honorGained=500,result="Win"}}})
    assert(A.playTime(late)==300 and late.duration==1800)
    assert(r.byMap[ab].hour==1200 and r.byMap[ab].farm.hour==600 and r.byMap[ab].farm.rpHour==60)
    assert(r.byMap[wsg].farm.hour==400 and r.byMap[wsg].farm.honorN==2)
    assert(r.byMap[wsg].farm.rpN==1 and r.byMap[wsg].farm.rpHour==400)
    assert(A.bestFarm(r,"hour",true)==ab and A.bestFarm(r,"rpHour",true)==wsg)
    assert(not A.bestFarm(A.summary(5,{matches={}}),"hour",true))
    assert(A.honor({matchHonor=80,honorGained=0})==0 and A.honor({matchHonor=80})==80)
end
assert(m.result=="Win" and m.honorGained==19 and m.net==19 and #m.rows==1 and #m.events==1 and #P.d.matches==1)
assert(P.d.ledger==nil and P.earned==19)
bg=false; P.tick()
now=now+50; bg=true; P.tick()
-- Both scoreboard APIs still return 19 from the previous match.
assert(P.matchHonor(P.d.live)==0 and P.earned==19)
assert(P.start==m.at and P.analytics.summary(1).n==1)
assert(not P.d.live.startRep and not P.d.live.repGained)
C_Reputation=nil
row.honorGained=0
event("UPDATE_BATTLEFIELD_SCORE")
assert(P.d.live.honorGained==0)
row.honorGained=19
bg=false; P.tick()
assert(P.d.matches[2].result=="Partial")
cmd("export")
assert(P.copy.edit.text:find("Warsong Gulch"))
do
    C_QuestLog={
        IsQuestFlaggedCompleted=function(id) return id==96912 end,
        IsOnQuest=function(id) return id==96913 or id==96921 end,
        ReadyForTurnIn=function(id) return id==96921 end,
        GetQuestObjectives=function() return {{numRequired=3,numFulfilled=2}} end,
    }
    P.openHome()
    P.model.go("quests")
    assert(P.model.currentQuest.week==10 and P.model.currentQuest.status=="Ready to turn in")
    assert(P.model.quests[2].status=="2 / 3")
    C_QuestLog.IsOnQuest=function(id) return id==96913 end
    P.refresh()
    assert(P.model.currentQuest.week==2)
    C_QuestLog.IsOnQuest=const(false)
    C_QuestLog.IsQuestFlaggedCompleted=const(true)
    P.refresh()
    assert(P.model.questCompletion==1)
    -- Count attempts even through pcall. A dead player must be able to
    -- use the location view without invoking or hooking the world map.
    local touched=0
    local function touch() touched=touched+1 end
    WorldMapFrame=setmetatable({},{__index=function() touch(); return touch end,__newindex=touch})
    OpenWorldMap,ShowUIPanel=touch,touch
    UnitIsDeadOrGhost=const(true)
    local button
    for _,hit in ipairs(P.window.ui.pools.hits) do
        if hit.visible and hit.x==1094 and hit.y==-84 then button=hit end
    end
    assert(button)
    button.action("LeftButton")
    assert(touched==0 and P.window:IsShown() and P.model.view.questLocation)
    -- Missing map art must still show the coordinates in the dashboard.
    local location=false
    for _,label in ipairs(P.window.ui.pools.text) do
        if label.visible and label.text:find("51.8, 27.2",1,true) then location=true end
    end
    assert(location)
    button.action("LeftButton")
    assert(touched==0 and not P.model.view.questLocation)
    WorldMapFrame,OpenWorldMap,ShowUIPanel,UnitIsDeadOrGhost,C_QuestLog=nil,nil,nil,nil,nil
end
-- A lifetime total includes logged matches. It must not be added to them.
do
    local scans=0
    local names={"Warsong Gulch battles","Warsong Gulch victories","Alterac Valley battles","Alterac Valley victories",
        "Arathi Basin battles","Arathi Basin victories","Darkspear Islands battles","Darkspear Island victories","Battlegrounds played","Battlegrounds won"}
    GetStatisticsCategoryList=function() scans=scans+1; return {22} end
    GetCategoryNumAchievements=function(cat) assert(cat==22); return #names end
    GetAchievementInfo=function(cat,i) return 100+i,names[i] end
    GetStatistic=function(id) return ({"1,200","600","246","139","184","111","42","22","1,672","872"})[id-100] end
    C_Reputation={GetFactionDataByID=function(id)
        if id==890 then return {name="Silverwing Sentinels",reaction=6,currentReactionThreshold=9000,nextReactionThreshold=21000,currentStanding=12000} end
    end}
    local bankItems={}
    local bag={[20560]=12,[20559]=8,[20558]=0,[274895]=20}
    C_Item.GetItemCount=function(id,bank,charges,reagent,account)
        assert(charges==false and reagent==false and account==false)
        if bank then return (bag[id] or 0)+(bankItems[id] or 0) end
        assert(bank==false)
        return bag[id]
    end
    P.openHome()
    assert(P.model.record(P.model.s,"All")==1672)
    P.saveProfile()
    assert(P.d.mapStats.All.games==1672 and P.d.mapStats.Frost.marks==12)
    assert(P.d.mapStats.Pines.rep[1]=="Silverwing Sentinels")
    assert(scans==1)
    do
        GetMerchantNumItems=const(2)
        GetMerchantItemID=function(i) return i==1 and 20071 or 20041 end
        C_MerchantFrame={GetItemInfo=function(i) return {price=i==1 and 12345 or 0,hasExtendedCost=i==2} end}
        GetMerchantItemCostInfo=const(2)
        GetMerchantItemCostItem=function(i,j)
            if j==1 then return nil,300,"currency:1792" end
            return nil,4,"item:20559"
        end
        event("MERCHANT_SHOW")
        assert(P.d.gearPrices[20071].money==12345 and P.d.gearPrices[20041].marks==4)
        GetMerchantNumItems,GetMerchantItemID,C_MerchantFrame,GetMerchantItemCostInfo,GetMerchantItemCostItem=nil,nil,nil,nil,nil
    end
    GetStatisticsCategoryList,GetCategoryNumAchievements,GetAchievementInfo,GetStatistic,C_Reputation=nil,nil,nil,nil,nil
    P.window:Hide()
end
-- A second battle provides real item-shaped mock data and a full roster.
local link="|cff0070dd|Hitem:456:9|h[Test Cap]|h|r"
local inventory={
    GetItemInfo=function(id) return "Test gear","item:"..id,3 end,
    GetItemIconByID=function(id) return id+9000 end,
}
for k,v in pairs(inventory) do C_Item[k]=v end
function GetInventoryItemID(unit,slot) if slot==1 then return 456 end end
function GetInventoryItemLink(unit,slot) if slot==1 then return link end end
function GameTooltip:SetInventoryItem(unit,slot) self.slot=slot end
function GameTooltip:SetHyperlink(value) self.link=value end
function GameTooltip:SetOwner(owner,anchor)
    assert(anchor=="ANCHOR_CURSOR","Tooltip must follow the pointer")
    self.owner=owner
end
function GameTooltip:IsOwned(owner) return self.owner==owner end
function GameTooltip:Hide() self.owner=false end
local function checkTooltip(h)
    h.scripts.OnEnter(h)
    assert(GameTooltip:IsOwned(h))
    h.scripts.OnLeave(h)
    assert(not GameTooltip:IsOwned(h))
end
-- Hovering a pooled button must rebuild the tooltip, including blank lines,
-- wrapped details and short, right-aligned values. Native item paths bypass it.
do
    local T=P.UI.tooltip
    local lines,fields
    function GameTooltip:SetText(title,r,g,b,alpha,wrap)
        assert(wrap and alpha==1 and r and g and b)
        self.text=title
        lines,fields={},{}
    end
    function GameTooltip:AddLine(text,r,g,b,wrap)
        assert(wrap and r and g and b)
        lines[#lines+1]=text
    end
    function GameTooltip:AddDoubleLine(left,right,r,g,b,vr,vg,vb)
        assert(r and g and b and vr and vg and vb)
        fields[left]=right
    end
    checkTooltip(P.minimap)
    assert(GameTooltip.text=="PvP Arsenal" and fields["Left-click"]=="Open dashboard" and fields.Drag=="Move button")
    local c=P.UI.canvas(CreateFrame())
    c:begin()
    local tip="Honor|n"..T.field("Current",1200,"honorGained").."|nDetails"..T.action("Open wishlist")
    local hover=c:hit(0,0,20,20,nil,tip)
    hover.scripts.OnEnter(hover)
    assert(GameTooltip.text=="Honor" and fields.Current==P.UI.statText("honorGained",1200))
    assert(lines[1]=="Details" and lines[2]==" " and lines[3]==T.color("Open wishlist","violet"))
    c:begin()
    assert(c:hit(0,0,20,20,nil,"Updated\nSecond line")==hover)
    assert(GameTooltip.text=="Updated" and #lines==1 and lines[1]=="Second line" and not next(fields))
    c:begin()
    c:hit(0,0,20,20,nil,nil)
    assert(not GameTooltip:IsOwned(hover))
    local _,_,equipped=c:item(0,0,20,456,1,true)
    equipped(GameTooltip)
    assert(GameTooltip.slot==1)
    local _,_,saved=c:item(0,0,20,link)
    saved(GameTooltip)
    assert(GameTooltip.link==link)
    -- A pooled item button follows the new item even with the mouse stationary.
    c:begin()
    c:item(0,0,20,link)
    hover.scripts.OnEnter(hover)
    assert(GameTooltip:IsOwned(hover) and GameTooltip.link==link)
    c:begin()
    c:item(0,0,20,20559)
    assert(GameTooltip:IsOwned(hover) and GameTooltip.link=="item:20559")
    hover.scripts.OnLeave(hover)
    assert(not GameTooltip:IsOwned(hover))
    GameTooltip.SetText,GameTooltip.AddLine,GameTooltip.AddDoubleLine=nil,nil,nil
end
C_PvP.GetPostMatchItemRewards=function() return {{link="item:777",quantity=2}} end
GetNumBattlefieldScores=const(20)
C_PvP.GetScoreInfo=function(i)
    return {name="Test"..i,killingBlows=2,honorableKills=18,deaths=3,damageDone=i*50,healingDone=44,honorGained=110}
end
bg=true; now=now+10; event("PLAYER_ENTERING_WORLD")
row.stats={{name="Flags Captured",pvpStatValue=2},{name="Flags Returned",pvpStatValue=0},
    {name=secret,pvpStatValue=100},{name="Hidden",pvpStatValue=secret}}
event("CHAT_MSG_BG_SYSTEM_ALLIANCE","A captured flag")
now=now+90; event("PVP_MATCH_COMPLETE",0,90)
row.stats=nil
local last=P.d.matches[3]
assert(last.objectives["Flags Captured"]==2 and last.objectives["Flags Returned"]==0 and not last.objectives.Hidden)
assert(last.links[1]==link and last.gear[1]==456 and last.items[1].id==777)
P.openHome()
P.model.match(last)
assert(P.model.m==last)
cmd("settings")
-- Queue HUD: independent currency/rank progress, delayed updates and rates.
bg=false
P.tick()
local rank={renownLevel=6,renownReputationEarned=225,renownLevelThreshold=1650}
C_MajorFactions={GetMajorFactionData=const(rank)}
local balance=0
C_CurrencyInfo.GetCurrencyInfo=function(id) return {quantity=id==1792 and points or balance} end
GetBattlefieldStatus=function(i) if i==1 then return "confirm","Alterac Valley" end end
local function alertShown(text)
    assert(not shown("Battle Alerts"),"Battle Alerts leaked into the main HUD")
    if not P.announcementPanel:IsShown() then return false end
    for _,l in ipairs(P.announcementPanel.ui.pools.text) do
        if l.visible and l.text==text then return true end
    end
    return false
end
local function announcementCount()
    if not P.announcementPanel:IsShown() then return 0 end
    local count=0
    for _,l in ipairs(P.announcementPanel.ui.pools.text) do
        if l.visible and l.x==P.announcementPanel.width-49 and l.text:match("^%d+s$") then count=count+1 end
    end
    return count
end
points=4876
cmd("session")
assert(P.earned==0 and P.earnedRP==0)
cmd("live") -- Dismiss the previous match before checking queue content.
do
    local currency=C_CurrencyInfo.GetCurrencyInfo
    C_CurrencyInfo.GetCurrencyInfo=function(id)
        if id==1792 then return {quantity=points,maxQuantity=30000,maxWeeklyQuantity=0} end
        if id==3468 then return {quantity=balance,quantityEarnedThisWeek=1200,maxWeeklyQuantity=4000} end
        return currency(id)
    end
    event("CURRENCY_DISPLAY_UPDATE")
    P.refresh()
    assert(P.model.honorCap==30000)
    assert(P.model.weekly=="1,200 / 4,000" and P.model.rankTip:find("2,800 remaining",1,true))
    C_CurrencyInfo.GetCurrencyInfo=currency
    event("CURRENCY_DISPLAY_UPDATE")
    P.refresh()
    assert(not P.model.rankTip:find("Weekly RP",1,true))
    P.window:Hide()
    P.render()
end
assert(P.hud.h==84 and shown("13.6%") and not shown("To rank 7   13.6%"))
do
    assert(shown("225 / 1,650"))
    local amount,pct=buttons["225 / 1,650"],buttons["13.6%"]
    assert(amount.height==16 and pct.height==16 and amount.y==-7 and pct.y==amount.y)
    local dashboard
    for _,hit in ipairs(P.hud.ui.pools.hits) do
        if hit.visible and hit.tip=="Open dashboard" then dashboard=hit end
    end
    assert(dashboard and dashboard.x==P.hud.ui.panelWidth-33)
    assert(amount.x+amount.width==pct.x and pct.x+pct.width==dashboard.x-P.UI.hud.inset-8)
    dashboard.action()
    assert(P.window:IsShown())
    dashboard.action()
    assert(not P.window:IsShown())
    local rank,step,threshold=P.rank,P.step,P.threshold
    P.rank,P.step,P.threshold=14,nil,nil
    P.render()
    assert(shown("Maximum") and shown("100.0%"))
    P.rank=6
    P.render()
    assert(shown("Unavailable") and not shown("100.0%"))
    P.rank,P.step,P.threshold=rank,step,threshold
    P.render()
end
for _,hit in ipairs(P.hud.ui.pools.hits) do
    assert(not hit.visible or (hit.tip~="Expand or collapse" and hit.tip~="Open journal"))
end
now=now+1800
points=points+600
rank.renownReputationEarned=325
P.tick()

assert(shown("Rank 6") and shown("19.7%") and shown("5,476"))
assert(shown("12") and shown("8") and shown("0") and shown("20"))
do
    local marks=0
    for _,hit in ipairs(P.hud.ui.pools.hits) do
        if hit.visible and hit.y==-34 and hit.width==20 then
            assert(hit.x==108+marks*62)
            marks=marks+1
        end
    end
    assert(marks==4)
end
assert(P.hud.h==122 and shown("Enter now") and not shown("KB") and not shown("0W   0L    —") and not shown("0W   1L    0%"))
assert(shown("+600") and shown("1,200/h") and shown("+100") and shown("200/h"))
assert(buttons["Enter now"].x+buttons["Enter now"].width==buttons["200/h"].x+buttons["200/h"].width)
do
    local aligned=0
    for _,label in ipairs(P.hud.ui.pools.text) do
        if label.visible and (label.text=="+600" or label.text=="5,476") then
            assert(label.x==34)
            if label.text=="+600" then assert(label.height==26) end
            aligned=aligned+1
        end
    end
    assert(aligned==2)
end
assert(buttons["1,200/h"].rgb=="c7cfe2" and buttons["200/h"].rgb=="c7cfe2")
points=points-1200
balance=100
P.tick()
assert(P.earned==600 and P.earnedRP==100)
rank.renownLevel=7
P.tick()
rank.renownReputationEarned=50
P.tick()
assert(P.earnedRP==1475)
cmd("session")
assert(P.earned==0 and P.earnedRP==0)
balance=155
P.tick()
assert(P.earnedRP==55)
-- A cached zero row, then the server refreshes only the indexed roster.
local requests=0
function RequestBattlefieldScoreData() requests=requests+1 end
row.damageDone,row.healingDone,row.honorGained=0,0,0
local mine={guid="ID",faction=1,damageDone=0,healingDone=0,deaths=0}
-- Scoreboard ranks must not depend on the separate personal rank tracker.
mine.classToken,mine.roleAssigned,mine.honorLevel="PRIEST",128,P.rank==14 and 13 or 14
local enemy={classToken="MAGE",honorLevel=11,roleAssigned=secret,guid="OTHER",name="Player",faction=0,damageDone=999999}
GetNumBattlefieldScores=const(2)
C_PvP.GetScoreInfo=function(i) return i==1 and enemy or mine end
bg=true
now=now+10
P.tick()
local active=P.d.live
do
    local function hit(ui,tip)
        for _,b in ipairs(ui.pools.hits) do
            if b.visible and b.tip==tip then return b.action end
        end
    end
    hit(P.hud.ui,"Team composition")()
    local f=P.teams
    local function has(text)
        for _,l in ipairs(f.ui.pools.text) do
            if l.visible and l.text==text then return true end
        end
    end
    assert(f:IsShown() and has("R11") and has("R"..mine.honorLevel))
    assert(not has("Avg. rank") and has("11.0") and has("Group by  •  None"))
    hit(f.ui,"Show Mage players")()
    assert(has("R11") and has("All classes") and not has("R"..mine.honorLevel))
    hit(f.ui,"Clear class filter")()
    assert(has("R"..mine.honorLevel) and not has("All classes"))
    local summary=P.interface.teamSummary(active)
    assert(summary.sides[1].total==1 and summary.sides[2].total==1)
    toggleUI()
    assert(not f:IsShown())
    toggleUI()
    assert(f:IsShown())
end
assert(requests==1 and active.damageDone==0 and active.horde==1 and active.alliance==1)
now=now+4; P.tick()
assert(requests==1)
now=now+1; P.tick()
assert(requests==2)
mine.damageDone,mine.healingDone,mine.honorGained=3245,421,19
mine.killingBlows,mine.honorableKills,mine.deaths=2,10,1
mine.stats={{pvpStatValue=0},{pvpStatValue=3}}
mine.honorLevel=nil
enemy.honorLevel=12
event("UPDATE_BATTLEFIELD_SCORE")
assert(P.teamRows[1].rank==12)
assert(requests==2 and active.damageDone==3245 and active.healingDone==421 and active.honorGained==19)
assert(active.killingBlows==2 and active.honorableKills==10 and active.deaths==1)
assert(active.stats[2]==3 and not shown("Damage") and not shown("Objective 2"))
row.damageDone=4000
mine.guid=nil; mine.name="Player"; mine.healingDone=800
event("UPDATE_BATTLEFIELD_SCORE")
assert(active.damageDone==4000 and active.healingDone==800)
local reads=P.metrics.rosters
now=now+5; P.tick()
assert(P.metrics.rosters==reads)
now=now+2; P.tick()
assert(P.metrics.rosters==reads+1)
P.view=1
P.render()
assert(shown("+0") and shown("0/h") and not shown("+19"))
points=points+60
balance=balance+30
now=now+48; P.tick()
assert(shown("+60") and not shown("+30") and shown("3,600/h") and not shown("1,800/h"))
assert(not shown("Damage"))
assert(shown("AFK est. 04:00") and not shown("01:00"))
do
    local oldTime,oldAuras=GetTime,C_UnitAuras
    GetTime=function() return 100 end
    C_UnitAuras={GetPlayerAuraBySpellID=function(id)
        if id==43681 then return {expirationTime=175} end
    end}
    P.tick()
    assert(shown("PvP! 01:15") and not shown("AFK est. 04:00"))
    event("PLAYER_STARTED_MOVING")
    assert(shown("PvP! 01:15"))
    GetTime,C_UnitAuras=oldTime,oldAuras
    P.tick()
end
assert(P.hud.h==74 and alertShown("Battle Alerts") and shown("01:00") and not shown("In battle    01:00"))
active.bars="2 / 1"
P.render()
assert(P.hud.h==74 and alertShown("Battle Alerts") and shown(active.bars))
local function headerGeometry()
    local positions={}
    for _,key in ipairs({"text","tex","hits"}) do
        for _,v in ipairs(P.hud.ui.pools[key]) do
            if v.visible and v.y>-74 and not (key=="text" and v.y==-28) then
                positions[#positions+1]=table.concat({key,v.x,v.y,v.width,v.height,rawget(v,"font") or 0},",")
            end
        end
    end
    return table.concat(positions,";")
end
local function checkFold()
    local folded=headerGeometry()
    P.view=3; P.render()
    assert(P.hud.h>74 and headerGeometry()==folded)
    P.view=1; P.render()
    assert(headerGeometry()==folded)
end
checkFold()
active.bars=nil
P.render()
checkFold()
P.view=3
P.tick()
assert(not shown("Last score update") and shown("01:00") and shown("+60") and not shown("Rank points") and not shown("+30"))
event("PVP_MATCH_COMPLETE",1,90)
P.render()
assert(shown("Damage") and shown("Healing") and not shown("Net honor / RP") and not P.teams:IsShown())
now=now+8
local oldSummary=P.analytics.summary(5)
mine.damageDone=5210
event("UPDATE_BATTLEFIELD_SCORE")
assert(P.completed.damageDone==5210 and #P.d.matches==4)
assert(P.analytics.summary(5)~=oldSummary and P.analytics.summary(5).best.damageDone==P.completed)
local unchanged=P.analytics.summary(5)
event("UPDATE_BATTLEFIELD_SCORE")
assert(P.analytics.summary(5)==unchanged)
local old=requests
bg=false; P.tick()
assert(requests==old)
-- The scoreboard has closed and the session already earned RP before entry.
assert(not P.completed and P.summary==active and active.rp==30)
assert(active.observedHonor==60 and active.matchHonor==19 and shown("+19"))
cmd("export")
assert(P.copy.edit.text:find("honorSource,observedHonor",1,true))
assert(P.copy.edit.text:find(",19,30,90,0,,scoreboard,60",1,true))
P.copy:Hide()
cmd("live")
assert(not P.summary)
rank.renownReputationEarned=200
event("CURRENCY_DISPLAY_UPDATE")
assert(active.rp==150 and not P.summary and P.analytics.summary(5)~=unchanged)
assert(P.d.matches[4].rp==150 and P.earnedRP==150)
balance=305
P.tick()
assert(active.rp==150 and P.earnedRP==205)
now=now+36
balance=325
P.tick()
assert(not P.summary and active.rp==150)
-- Timer arriving during load, resync, start and late entry.
local elapsed=0
C_PvP.GetActiveMatchDuration=function() return elapsed end
-- Already inside before the first warning. Time spent loading must not
-- become extra countdown time or trigger an early switch to elapsed.
local opened=now-14
GetBattlefieldInstanceRunTime=function() return (now-opened)*1000 end
C_PvP.HasMatchStarted=const(false)
elapsed=14
bg=true; P.tick()
for view=1,3 do
    P.view=view; P.render()
    assert(shown("Est. 01:46") and P.d.live.duration==0)
end
now=now+46; elapsed=60; P.tick()
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Battle for Arathi Basin will begin in 1 minute.")
assert(shown("01:00") and not P.d.live.estimatedStart and alertShown("60s start warning"))
now=now+30; elapsed=90; P.tick()
assert(shown("00:30") and alertShown("30s start warning"))
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Battle for Arathi Basin will begin in 30 seconds.")
assert(announcementCount()==1)
now=now+27; P.tick()
assert(shown("00:03"))
elapsed=0
event("PLAYER_STARTED_MOVING")
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Battle for Arathi Basin has begun!")
assert(shown("00:00") and not P.d.live.startsAt)
now=now+4; P.tick()
assert(shown("00:04"))
bg=false; P.tick()
C_PvP.HasMatchStarted=nil
GetBattlefieldInstanceRunTime=nil
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","1 minute until the battle for Alterac Valley begins.")
now=now+8; bg=true; P.tick()
assert(shown("00:52"))
bg=false; P.tick()
elapsed=7; bg=true; P.tick()
assert(shown("00:07"))
-- A positive duration on entry alone cannot distinguish loading from
-- live play. Wait for a server timer and do not treat it as a dismissal.
P.cfg.buffReminder=true
assert(not select(2,P.buffReport(P.d.live)))
P.d.live.bars="1 / 0"
event("START_TIMER",0,45)
assert(P.d.live.engaged and not select(2,P.buffReport(P.d.live)))
P.d.live.bars="0 / 0"
event("START_TIMER",0,45)
assert(not P.d.live.buffChecked and select(2,P.buffReport(P.d.live)))
P.cfg.buffReminder=false
now=now+2; P.tick()
assert(shown("00:43"))
-- A timer-only match can cross a warning between ticks without any chat.
now=now+14; P.tick()
assert(alertShown("30s start warning") and announcementCount()==1)
now=now+29; elapsed=0; P.tick()
assert(alertShown("Battle started") and P.d.live.engaged)
event("PVP_MATCH_ACTIVE")
assert(announcementCount()==1)
P.cfg.buffReminder=true
event("START_TIMER",0,30)
assert(not select(2,P.buffReport(P.d.live)) and P.d.live.engaged)
P.cfg.buffReminder=false
bg=false; P.tick()
elapsed=0
event("START_TIMER",0,90)
now=now+5
bg=true; P.tick()
P.view=1; P.render()
assert(shown("01:25") and P.hud.h==74 and alertShown("Battle Alerts"))
checkFold()
event("START_TIMER",2,3)
P.tick()
assert(shown("01:25"))
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","30 seconds until the battle for Alterac Valley begins!")
assert(shown("00:30"))
do
    local oldCount,oldChat,oldAuras=GetNumGroupMembers,C_ChatInfo,C_UnitAuras
    local roster={raid1="PRIEST",raid2="PALADIN",raid3="WARRIOR"}
    local buffs={raid1={"Prayer of Fortitude","Blessing of Kings"},raid2={"Power Word: Fortitude","Greater Blessing of Might"},
        raid3={"Blessing of Wisdom"}}
    local scans=0
    local function forbidden() error("Buff reminder sent automatically") end
    C_ChatInfo={SendChatMessage=forbidden,SendAddonMessage=forbidden}
    IsInRaid=const(true)
    GetNumGroupMembers=const(6)
    UnitClass=function(u) return u,roster[u] end
    UnitIsConnected=function(u) return u~="raid5" end
    UnitIsVisible=function(u) return u~="raid6" end
    C_UnitAuras={GetAuraDataByIndex=function(u,i,filter)
        assert(filter=="HELPFUL")
        scans=scans+1
        local name=buffs[u] and buffs[u][i]
        if name then return {name=name} end
    end}
    P.cfg.buffReminder,P.cfg.buffSeconds=true,10
    local match=P.d.live
    event("START_TIMER",0,30)
    now=now+9; P.tick()
    P.cfg.buffSeconds=20
    assert(not P.buffReport(match) and scans==0)
    now=now+1; P.tick()
    assert(P.buffReport(match)=="Please buff: Fortitude (1)")
    local readCount=scans
    assert(readCount>0 and P.buffReport(match) and scans==readCount)
    P.cfg.buffSeconds=10
    now=now+9; P.tick()
    assert(not P.buffReport(match))
    now=now+1; P.tick()
    assert(P.buffReport(match)=="Please buff: Fortitude (1)" and scans>readCount)
    now=now+1; P.tick()
    assert(P.isBuffReminder(P.buffReport(match)))
    assert(P.isBuffReminder("Missing buffs (players): Fortitude (1)"))
    local function check(expected,options)
        local m=options or {}
        m.waiting=true
        m.startsAt=m.startsAt or now+10
        local text=P.buffReport(m)
        assert(text==(expected and "Please buff: "..expected or nil),tostring(text))
    end
    -- A home party can be selected while the battleground raid is available.
    local previousCategory=LE_PARTY_CATEGORY_INSTANCE
    LE_PARTY_CATEGORY_INSTANCE=2
    IsInRaid=function(category) return category==2 end
    GetNumGroupMembers=function(category) return category==2 and 3 or 0 end
    check("Fortitude (1)")
    LE_PARTY_CATEGORY_INSTANCE=previousCategory
    IsInRaid,GetNumGroupMembers=const(true),const(6)
    check("Fortitude (1)",{estimatedStart=true})
    check("Fortitude (1)",{startsAt=now+9,at=now})
    check(nil,{estimatedStart=true,startsAt=now+11})
    check(nil,{estimatedStart=true,startsAt=now})
    assert(not P.buffReport({waiting=true}))
    check(nil,{engaged=true})
    P.cfg.buffSeconds=0
    local function suppressed(m)
        local text,status=P.buffReport(m)
        assert(not text and not status)
    end
    suppressed({waiting=true})
    suppressed({waiting=true,startsAt=now})
    suppressed({waiting=true,startsAt=now+20,joinedLate=true})
    suppressed({map="Darkspear Islands",waiting=true,startsAt=now+38,bars="0 / 10"})
    check("Fortitude (1)",{map="Alterac Valley",bars="600 / 600",startsAt=now+38})
    suppressed({waiting=true,engaged=true})
    C_PvP.HasMatchStarted=const(false)
    suppressed({waiting=true,estimateExpired=true})
    C_PvP.HasMatchStarted=nil
    P.cfg.buffSeconds=10
    check(nil,{startsAt=now})
    check(nil,{ended=now})
    check(nil,{buffChecked=true})
    P.cfg.buffReminder=false
    check(nil)
    P.cfg.buffReminder=true
    roster.raid3,roster.raid4="MAGE","DRUID"
    check("Fortitude (2), Mark (4), Intellect (4), Blessings (1)")
    do
        local book,spells=C_SpellBook,C_Spell
        C_SpellBook={IsSpellKnown=const(true)}
        C_Spell={IsSpellInRange=function(_,unit) return unit~="raid1" end}
        local _,_,missing=P.buffReport(match,true)
        for i,class in ipairs({"PRIEST","DRUID","MAGE","PALADIN"}) do
            roster.player=class
            local rows=P.buffRows(missing)
            assert(#rows==4)
            local group=rows[i]
            assert(group.group and group.own)
            assert(group.name==({"Prayer of Fortitude","Gift of the Wild","Arcane Brilliance","Greater Blessing of Might"})[i])
            for k,row in ipairs(rows) do
                if k==i then
                    assert(row.own and row.unit==({"raid3","raid2","raid2","raid4"})[i])
                else assert(not row.own and not row.unit) end
            end
        end
        C_SpellBook.IsSpellKnown=const(false)
        assert(not P.buffRows(missing)[4].unit)
        C_SpellBook,C_Spell=book,spells
        roster.player=nil
    end
    roster.raid3,roster.raid4="WARRIOR",nil
    roster.raid5,roster.raid6="MAGE","DRUID"
    buffs.raid3[2]="Power Word: Fortitude"
    -- The druid can provide Mark even though we cannot inspect or target them.
    -- The disconnected mage is not a provider.
    check("Mark (3)")
    roster.raid6=nil
    check(nil)
    roster.raid4="PALADIN"
    buffs.raid4={"Prayer of Fortitude","Blessing of Kings","Greater Blessing of Kings"}
    check("Blessings (4)")
    do
        local book,scan=C_SpellBook,C_UnitAuras.GetAuraDataByIndex
        C_SpellBook={IsSpellKnown=function(id) return id==19740 or id==19742 or id==25894 end}
        roster.player="PALADIN"
        C_UnitAuras.GetAuraDataByIndex=function(unit,i,filter)
            local aura=scan(unit,i,filter)
            if aura and unit=="raid1" then aura.sourceUnit="player" end
            return aura
        end
        local _,_,missing=P.buffReport(match,true)
        local normal,greater=P.buffRows(missing,0),P.buffRows(missing,1)
        assert(#normal==1 and #greater==1)
        local might,wisdom=normal[1],greater[1]
        assert(might.cycle and might.name=="Blessing of Might" and might.unit=="raid3")
        assert(wisdom.group and wisdom.name=="Greater Blessing of Wisdom" and wisdom.unit=="raid2")
        roster.player=nil
        C_SpellBook,C_UnitAuras.GetAuraDataByIndex=book,scan
    end
    for i=1,4 do buffs["raid"..i][3]="Blessing of Sanctuary" end
    check(nil)
    roster.raid3="PALADIN"
    check(nil)
    buffs.raid3={secret}
    local text,status,unverified=P.buffReport({waiting=true,startsAt=now+10})
    assert(text=="Please check buffs: Fortitude, Blessings" and not status and P.isBuffReminder(text))
    assert(#unverified[1]==0 and unverified[1].unknown==1)
    do
        local index,secrets=C_UnitAuras.GetAuraDataByIndex,C_Secrets
        -- A restricted field does not invalidate a readable rank or name.
        C_UnitAuras.GetAuraDataByIndex=function(unit,i)
            if i==1 then return {name=secret,spellId=10938} end
            if i==2 then return {name="Blessing of Kings",spellId=secret} end
            if i==3 then return {name=secret,spellId=25916} end
        end
        local _,covered=P.buffReport(match,true)
        assert(covered=="No buffs missing")
        -- An unrelated unreadable aura can precede a readable group spell.
        C_UnitAuras.GetAuraDataByIndex=function(unit,i)
            if i==1 then return {name=secret,spellId=secret} end
            if i==2 then return {spellId=25898} end
            if i==3 then return {spellId=25918} end
            if unit=="raid4" and i==4 then return {spellId=21564} end
        end
        C_UnitAuras.GetUnitAuraBySpellID=function(unit,id)
            if id==21564 and unit=="raid1" then return {spellId=id} end
            if id==2791 and unit=="raid2" then return {spellId=id} end
        end
        check("Fortitude (1)")
        local queried=false
        C_Secrets={ShouldSpellAuraBeSecret=function(id) return id==21564 end}
        C_UnitAuras.GetUnitAuraBySpellID=function(unit,id)
            if id==21564 then queried=true end
            if id==1243 then error("Unavailable") end
        end
        local prompt,_,unknown=P.buffReport(match,true)
        assert(not queried and prompt=="Please check buffs: Fortitude")
        assert(#unknown[1]==0 and unknown[1].unknown==3)
        C_UnitAuras.GetAuraDataByIndex=index
        C_UnitAuras.GetUnitAuraBySpellID,C_Secrets=nil,secrets
    end
    IsInRaid=const(false)
    GetNumSubgroupMembers=const(2)
    roster.player,roster.party1,roster.party2="MAGE","DRUID","ROGUE"
    buffs.player={"Arcane Brilliance","Mark of the Wild"}
    buffs.party2={"Gift of the Wild"}
    check("Mark (1), Intellect (1)")
    do
        local api,secrets,spell=C_UnitAuras,C_Secrets,C_Spell
        local listed,queried=false,false
        C_Spell={GetSpellName=function(id) if id==21850 or id==21849 then return "Don du fauve" end end}
        C_Secrets={ShouldAurasBeSecret=const(true),ShouldSpellAuraBeSecret=const(false)}
        C_UnitAuras={
            GetAuraDataByIndex=function() listed=true end,
            GetAuraDataBySpellName=function(unit,name,filter)
                assert(filter=="HELPFUL")
                if name=="Don du fauve" or (name=="Arcane Brilliance" and unit=="player") then
                    return {sourceUnit="party1"}
                end
            end,
        }
        check("Intellect (1)")
        assert(not listed and P.d.lastBuffScan.names==4)
        -- Name lookups may come back empty even when an exact rank is available.
        C_UnitAuras.GetUnitAuraBySpellID=function(unit,id)
            if unit=="party1" and id==10156 then return {spellId=id} end
        end
        check(nil)
        assert(P.d.lastBuffScan.ids==1)
        C_Secrets.ShouldSpellAuraBeSecret=nil
        C_Secrets.GetSpellAuraSecrecy=function(id) return id==10156 and 0 or 2 end
        C_UnitAuras.GetAuraDataBySpellName=function() queried=true end
        C_UnitAuras.GetUnitAuraBySpellID=function(unit,id)
            if id~=10156 then queried=true end
            if unit=="party1" then return {spellId=id} end
        end
        local prompt,_,missing=P.buffReport({waiting=true,startsAt=now+10})
        assert(prompt=="Please check buffs: Mark, Intellect" and not queried and not listed)
        assert(missing[2].unknown==3 and missing[3].unknown==1)
        cmd("buffs")
        assert(P.copy.edit.text:find("WoW restricts aura lists") and P.copy.edit.text:find("visible 3"))
        assert(P.copy.edit.text:find("by spell ID 1") and not P.copy.edit.text:find("party1"))
        P.copy:Hide()
        -- An empty list cannot prove that a restricted buff is missing.
        C_Secrets={ShouldAurasBeSecret=const(false),ShouldSpellAuraBeSecret=const(true)}
        assert(P.buffReport({waiting=true,startsAt=now+10})==prompt and listed and not queried)
        C_UnitAuras,C_Secrets,C_Spell=api,secrets,spell
    end
    do
        -- Unknown-only rows should survive alongside confirmed requests in chat.
        local exists=UnitExists
        UnitExists=function(unit) return unit=="party1" end
        roster.party1=secret
        roster.party2="DRUID"
        buffs.party2[2]="Arcane Intellect"
        local prompt,_,missing=P.buffReport({waiting=true,startsAt=now+10},true)
        assert(prompt=="Please buff: Mark (1). Please check buffs: Intellect",tostring(prompt))
        assert(missing[2][1].unit=="party1" and missing[3].unknown==1 and #missing[3]==0)
        UnitExists=exists
    end
    P.cfg.buffReminder=false
    GetNumGroupMembers,C_ChatInfo,C_UnitAuras=oldCount,oldChat,oldAuras
    IsInRaid,GetNumSubgroupMembers,UnitClass,UnitIsConnected,UnitIsVisible=nil,nil,nil,nil,nil
end
assert(shown("00:09"))
event("PVP_MATCH_ACTIVE")
assert(shown("00:09") and P.d.live.waiting)
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Battle for Warsong Gulch has begun!")
assert(shown("00:00") and not P.d.live.startsAt and alertShown("Battle started"))
elapsed=25; P.tick()
assert(shown("00:25"))
bg=false; P.tick()
elapsed=0; bg=true; P.tick()
assert(shown("Waiting"))
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","Die Schlacht beginnt in 30 Sekunden!")
assert(shown("00:30"))
-- A long preparation phase alone cannot invalidate a server warning.
elapsed=150; P.tick()
assert(shown("00:30") and P.d.live.waiting)
C_PvP.HasMatchStarted=const(true)
P.tick()
C_PvP.HasMatchStarted=nil
assert(shown("02:30") and not P.d.live.startsAt)
local rep={name="Silverwing Sentinels",reaction=6,currentReactionThreshold=9000,nextReactionThreshold=21000,currentStanding=12000}
FACTION_STANDING_LABEL6="Honored"
FACTION_STANDING_LABEL8="Exalted"
local factionID
C_Reputation={GetFactionDataByID=function(id) factionID=id; return rep end}
P.view=1
P.render()
local function checkBanner(height)
    assert(P.hud.ui.pools.tex[1].height==height)
    assert(P.hud.ui.pools.text[1].x==34)
    P.checkPanelIcon(P.hud,1)
end
assert(not factionID and P.hud.h==74 and alertShown("Battle Alerts"))
checkBanner(74)
cmd("settings")
local function toggleRep()
    P.setting("Reputation bar")
end
toggleRep()
assert(P.cfg.showReputation and factionID==890 and shown("25.0%") and not shown(rep.name) and P.hud.h==95 and alertShown("Battle Alerts"))
checkBanner(74)
assert(shown("3,000 / 12,000") and buttons["3,000 / 12,000"].y==-54 and buttons["3,000 / 12,000"].height==20)
local repHit
for _,h in ipairs(P.hud.ui.pools.hits) do
    if h.visible and type(h.tip)=="string" and h.tip:find(rep.name,1,true) then repHit=h end
end
checkTooltip(assert(repHit))
assert(buttons["25.0%"].align=="RIGHT")
P.view=3
rep.currentStanding=15000
P.tick()
assert(shown("6,000 / 12,000"))
checkBanner(74)
P.view=1
P.team=0
rep.reaction=8; rep.nextReactionThreshold=rep.currentReactionThreshold
P.render()
assert(factionID==889 and P.hud.h==74 and not shown("Maximum standing") and not shown("Exalted"))
assert(P.cfg.hideExalted)
P.setting("Hide Exalted")
assert(shown("Exalted") and shown("100.0%") and P.hud.h==95)
P.setting("Hide Exalted")
assert(not shown("Exalted") and P.hud.h==74)
local colors={}
local originalBar=P.UI.bar
function P.UI:bar(x,y,w,h,progress,color,trackAlpha)
    if w==226 then assert(x==12 and y==58 and h==12 and trackAlpha==.78); colors[color]=true end
    return originalBar(self,x,y,w,h,progress,color,trackAlpha)
end
rep.nextReactionThreshold=21000
for i=1,8 do rep.reaction=i; P.render() end
local count=0
for _ in pairs(colors) do count=count+1 end
assert(count==1)
local map=P.d.live.map
rep.reaction=6
for _,name in ipairs({"Alterac Valley","Arathi Basin","Darkspear Islands","Warsong Gulch"}) do
    P.d.live.map=name
    P.render()
    assert(shown("6,000 / 12,000"))
    P.setting(name.." rep")
    assert(not shown("6,000 / 12,000") and P.hud.h==74)
    P.d.live.map=name==map and "Arathi Basin" or map
    P.render()
    assert(shown("6,000 / 12,000"))
    P.d.live.map=name
    P.setting(name.." rep")
    assert(shown("6,000 / 12,000"))
end
P.d.live.map=map
count=0
for _ in pairs(colors) do count=count+1 end
assert(count==1 and colors["674b99"])
P.UI.bar=originalBar
rep.currentStanding=secret; rep.reaction=6; rep.nextReactionThreshold=21000
P.render()
assert(P.hud.h==74 and alertShown("Battle Alerts"))
checkBanner(74)
toggleRep()
assert(not P.cfg.showReputation)
for _,style in ipairs({"Tile","Card","Strip","Dusk","Frost","Basin","Pines","Isles","Clock"}) do
    local hud=P.hud.ui:art(style,0,0,20,20)
    local journal=P.window.ui:art(style,0,0,20,20)
    assert(journal.uv[1]==0 and journal.uv[2]==1)
    assert((hud.uv[1]>0)==(style~="Clock"))
    local src=assert(io.open(addon.."/Media/"..style..".tga","rb"))
    local bytes=src:read("*a"); src:close()
    local w,h=bytes:byte(13)+256*bytes:byte(14),bytes:byte(15)+256*bytes:byte(16)
    if style~="Clock" then
        for _,u in ipairs({hud.uv[1],hud.uv[2]}) do
            for _,v in ipairs({hud.uv[3],hud.uv[4]}) do
                local pos=18+4*(math.floor(h*v)*w+math.floor(w*u)+1)
                assert(bytes:byte(pos)==255,style.." has a transparent corner")
            end
        end
    end
end
-- Settings cards and future dashboard panels must not scale their corner masks.
do
    local canvas=P.UI.canvas(CreateFrame())
    for _,size in ipairs({{480,322},{448,322},{944,90},{200,500},{300,300},{64,64}}) do
        local w,h=unpack(size)
        canvas:begin()
        canvas:card(10,20,w,h)
        canvas:finish()
        local area,corners=0,0
        local textures=canvas.pools.tex
        for i=1,textures.used do
            local t=textures[i]
            assert(t.x>=10 and t.x+t.width<=10+w and -t.y>=20 and -t.y+t.height<=20+h)
            for j=1,i-1 do
                local u=textures[j]
                assert(t.x+t.width<=u.x or u.x+u.width<=t.x or
                    -t.y+t.height<=-u.y or -u.y+u.height<=-t.y)
            end
            area=area+t.width*t.height
            local l,r,top,bottom=unpack(t.uv)
            if (l==0 or r==1) and (top==0 or bottom==1) then
                corners=corners+1
                assert(t.width==9 and t.height==9)
                assert((l==0)==(t.x==10) and (top==0)==(-t.y==20))
            end
        end
        assert(corners==4 and area==w*h)
    end
end
-- Objective state is populated while the player uses Small, too.
local O=P.objectives
local function send(match,side,text)
    O.message(match,"CHAT_MSG_BG_SYSTEM_"..side,text)
end
local ab={map="Arathi Basin",opening=true,team=1}
local function claim(target,side)
    send(ab,side,"Test claims the "..target.."! If left unchallenged, the "..side.." will control it!")
end
claim("Stables","ALLIANCE")
local st=ab.nodes[1]
assert(st.ends==now+60 and st.side=="Alliance" and #ab.nodes==5)
now=now+20
ab.markers={{name="Stables",state="Contested"}}
O.markers(ab)
assert(st.ends==now+40)
send(ab,"NEUTRAL","The Alliance has taken the Stables!")
assert(not st.ends and st.state=="Alliance")
send(ab,"HORDE","Someone has assaulted the Stables!")
assert(st.side=="Horde" and st.ends==now+60)
send(ab,"ALLIANCE","Someone has defended the Stables!")
assert(st.state=="Alliance" and not st.ends)
for _,base in ipairs({"Blacksmith","Gold Mine"}) do send(ab,"NEUTRAL","The Alliance has taken the "..base.."!") end
for _,base in ipairs({"Farm","Lumber Mill"}) do send(ab,"NEUTRAL","The Horde has taken the "..base.."!") end
local left,right=1240,980
C_UIWidgetManager={GetTopCenterWidgetSetID=const(1),GetAllWidgetsBySetID=const({{widgetID=1}}),
    GetDoubleStatusBarWidgetVisualizationInfo=function()
        return {shownState=1,leftBarValue=left,rightBarValue=right,leftBarMax=2000}
    end}
O.update(ab)
local outcome,seconds=O.forecast(ab,left,right)
assert(outcome=="Win" and seconds==456)
now=now+3; O.update(ab)
assert(select(2,O.forecast(ab,left,right))==453)
ab.team=0
assert(O.forecast(ab,left,right)=="Loss")
now=now+21; O.update(ab)
assert(not O.forecast(ab,left,right))
left=secret; O.update(ab)
assert(ab.bars=="1240 / 980" and not O.forecast(ab,1240,980))
left=1240
O.update(ab)
send(ab,"HORDE","Someone has assaulted the Gold Mine!")
local projected,eta=O.forecast(ab,1240,980)
assert(projected=="Win" and eta>600 and eta<650)
now=now+61
assert(not O.forecast(ab,1240,980))
send(ab,"NEUTRAL","The Horde has taken control of the Gold Mine!")
assert(ab.nodes[4].state=="Horde")
local late={map="Arathi Basin",markers={{name="Farm",state="Contested",side="Alliance"}}}
O.markers(late)
assert(late.nodes[5].state=="Contested" and not late.nodes[5].ends and not O.forecast(late,100,50))
do
    local saved,view=P.d.live,P.view
    local game={map="Alterac Valley",opening=true,team=1,events={},duration=245,at=now-245}
    P.d.live,P.view=game,2
    local yell="The West Frostwolf Tower is under attack! If left unchecked, the Alliance will destroy it!"
    event("CHAT_MSG_MONSTER_YELL",yell,"Herald")
    local west=game.nodes[8]
    local deadline=now+301
    assert(west.ends==deadline and west.side=="Alliance" and shown("05:01"))
    assert(not alertShown("Game") and alertShown("West FW") and alertShown("Under attack"))
    event("CHAT_MSG_RAID_BOSS_EMOTE",yell)
    P.render()
    assert(announcementCount()==1)
    game.markers={{name=west.name,state="Horde",explicit=true}}
    now=now+12; O.update(game,true)
    event("CHAT_MSG_RAID_BOSS_EMOTE",yell)
    assert(west.ends==deadline and shown("04:49"))
    event("CHAT_MSG_MONSTER_YELL","The Snowfall Graveyard is under attack! If left unchecked, the Horde will take it!")
    P.view=3; P.render()
    assert(shown("04:49") and shown("05:01"))
    assert(buttons["West Frostwolf"].y==buttons["04:49"].y and buttons["West Frostwolf"].x==200)
    assert(buttons["Snowfall Graveyard"].y==buttons["05:01"].y and buttons["Snowfall Graveyard"].x==18)
    event("CHAT_MSG_MONSTER_YELL","The West Frostwolf Tower was saved by the Horde!")
    assert(not west.ends and west.state=="Horde" and game.nodes[12].ends)
    local tower={name="Iceblood Tower",state="Contested",explicit=true}
    game.markers={tower}; O.markers(game)
    assert(not game.nodes[5].ends)
    tower.state="Horde"; O.markers(game)
    tower.state="Contested"; O.markers(game)
    assert(game.nodes[5].ends==now+301)
    tower.state="Destroyed"; O.markers(game)
    assert(not game.nodes[5].ends)
    P.d.live,P.view=saved,view
end
-- Screenshot regression: four simultaneous assaults without readable yells.
do
    local saved,view,poi=P.d.live,P.view,C_AreaPoiInfo
    local game={map="Alterac Valley",opening=true,team=1,events={},duration=293,at=now-293}
    P.d.live,P.view=game,2
    local ids={1354,1407,1400,1369,1388,999}
    C_AreaPoiInfo={
        GetAreaPOIForMap=function(map) assert(map==123); return ids end,
        GetAreaPOIInfo=const({name="Tower Point",description="Horde Controlled"}),
        GetAreaPOISecondsLeft=function(id) if id==1388 then return 154 end end,
    }
    event("AREA_POIS_UPDATED")
    for _,i in ipairs({1,6,10,14}) do
        assert(game.nodes[i].ends==now+301 and game.nodes[i].state=="Contested")
    end
    assert(game.nodes[1].side=="Horde" and game.nodes[6].side=="Alliance")
    assert(shown("02:34") and shown("05:01"))
    now=now+12
    event("AREA_POIS_UPDATED")
    assert(shown("04:49") and game.nodes[6].ends==now+289)
    ids={1354,1400,1369,1388,999}
    event("AREA_POIS_UPDATED")
    assert(game.nodes[6].state=="Horde" and not game.nodes[6].ends)
    local late={map=game.map,joinedLate=true,markers=game.markers}
    O.markers(late)
    assert(not late.nodes[1].ends and late.nodes[12].ends==now+154)
    P.d.live,P.view,C_AreaPoiInfo=saved,view,poi
end
local av={map="Alterac Valley"}
send(av,"ALLIANCE","Tower Point is under attack! If left unchallenged, the Alliance will destroy it!")
assert(av.nodes[6].ends==now+301)
send(av,"NEUTRAL","Tower Point was destroyed by the Alliance!")
assert(av.nodes[6].state=="Destroyed" and not av.nodes[6].ends)
now=now+3
av.markers={{name="Tower Point",state="Horde"}}
O.markers(av)
assert(av.nodes[6].state=="Destroyed")
do
    local game={map="Alterac Valley",opening=true,team=0,events={},duration=140}
    send(game,"NEUTRAL","North Dun Baldar Bunker was destroyed by the Horde!")
    send(game,"NEUTRAL","North Dun Baldar Bunker was destroyed by the Horde!")
    send(game,"ALLIANCE","Tower Point is under attack!")
    send(game,"ALLIANCE","The Alliance has taken the Iceblood Graveyard!")
    local preview,view=P.d.live,P.view
    P.d.live=game
    P.view=1; P.render()
    assert(shown("4 / 3") and alertShown("Destroyed") and alertShown("Battle Alerts") and not shown("Graveyards"))
    local function checkScores(left,right,icons)
        local bar,icon=P.UI.bar,P.UI.icon
        local scores,assets={},{}
        local top
        function P.UI:bar(x,y,w,h,progress,color,...)
            if w==162 and not scores[x] then
                assert(h==2)
                scores[x]=progress
                top=y+11
            end
            return bar(self,x,y,w,h,progress,color,...)
        end
        function P.UI:icon(asset,x,y,size,color)
            if top and (y==top or y==top-3) then
                assets[#assets+1]=asset=="Clock" and "*" or asset=="Close" and "X" or color=="dim" and "?" or asset=="Bunker" and "B" or asset=="Tower" and "T" or "!"
            end
            return icon(self,asset,x,y,size,color)
        end
        P.view=2; P.render()
        P.UI.bar,P.UI.icon=bar,icon
        assert(scores[12]==left and scores[194]==right)
        assert(table.concat(assets)==icons,table.concat(assets))
    end
    checkScores(1,.75,"TT*TTXBBB")
    assert(shown("3/4") and shown("4/4") and not shown("4 / 3") and shown("Snowfall Graveyard"))
    assert(shown("Towers") and shown("Bunkers") and shown("05:01"))
    assert(buttons["DB South"].rgb=="79bdff" and buttons["Aid Station"].rgb=="79bdff")
    assert(buttons["West Frostwolf"].rgb=="ff879c" and buttons["Relief Hut"].rgb=="ff879c")
    assert(buttons["DB North"].rgb=="9aa9c5" and buttons["Tower Point"].rgb=="ffffff")
    local function checkColumns()
        assert(buttons["Towers"].y==buttons["Bunkers"].y)
        -- The feed may repeat the objective name below the map.
        local tower
        for _,label in ipairs(P.hud.ui.pools.text) do
            if label.visible and label.text=="Tower Point" and (label.x==18 or label.x==200) and label.height==26 then tower=label end
        end
        assert(tower and buttons["DB South"].y==tower.y)
        local matches=0
        for _,label in ipairs(P.hud.ui.pools.text) do
            if label.visible and label.text=="Iceblood" then
                matches=matches+1
                local graveyard=label.y==buttons["Aid Station"].y
                assert(graveyard or label.y==buttons["DB North"].y)
                assert(label.height==26 and label.rgb==(graveyard and "79bdff" or "ff879c"))
            end
        end
        assert(matches==2)
        assert(buttons["Tower Point"].rgb=="ffffff")
    end
    checkColumns()
    game.nodes[12].state="Horde"
    game.team=1; P.render()
    checkColumns()
    assert(buttons["Snowfall Graveyard"].rgb=="ff879c")
    game.nodes[12].state="Contested"
    game.nodes[12].side="Alliance"
    game.team=0; P.render()
    assert(buttons["Snowfall Graveyard"].rgb=="ffffff")
    assert(O.report(game,"TP 2 incoming","Scout"))
    P.render()
    assert(alertShown("2 Incoming") and alertShown("Battle Alerts") and shown("Snowfall Graveyard"))
    game.team=1; P.render()
    assert(shown("Alliance") and shown("Horde"))
    P.view=1; P.render()
    assert(shown("3 / 4"))
    P.view=3; P.render()
    assert(not shown("3 / 4") and shown("3/4") and shown("4/4"))
    for i=1,3 do game.nodes[i].state="Destroyed" end
    checkScores(.25,1,"XXXBTT*TT")
    assert(shown("1/4"))
    for i=4,6 do game.nodes[i].state="Destroyed" end
    checkScores(0,.5,"XXXXXXTT")
    assert(shown("0/4") and shown("2/4") and not shown("4/4"))
    P.view=1; P.render()
    assert(shown("0 / 2"))
    game.team=0; P.render()
    assert(shown("2 / 0"))
    game.nodes[7].state="Unknown"; P.render()
    assert(shown("1+ / 0"))
    checkScores(.25,0,"XX?TXXXX")
    assert(shown("1+/4"))
    for i=5,8 do game.nodes[i].state="Unknown" end
    checkScores(0,0,"????XXXX")
    for i=1,8 do game.nodes[i].state=i<=4 and "Alliance" or "Horde" end
    checkScores(1,1,"TTTTBBBB")
    assert(shown("4/4"))
    P.d.live,P.view=preview,view
end
local di={map="Darkspear Islands",opening=true,team=1}
send(di,"NEUTRAL","The Alliance has taken control of the Shipwreck Cove!")
send(di,"NEUTRAL","The Horde has taken control of the Abandoned Tower!")
send(di,"NEUTRAL","The flag has been dropped!")
assert(di.nodes[1].state=="Alliance" and di.nodes[2].state=="Horde" and di.nodes[5].ends==now+10)
for j=1,30 do
    now=now+1; left=100+j*2; right=200+j; O.update(di)
end
assert(O.forecast(di,left,right)=="Win")
-- Deposits change the remaining score, never the measured scoring rate.
left=left+100; O.update(di)
assert(di.bars=="260 / 230" and select(2,O.forecast(di,left,right))==870)
-- Sustained Darkspear income must survive multiple sample windows.
do
    local savedTime,savedLeft,savedRight=now,left,right
    local game={map=di.map,opening=true,team=1}
    send(game,"ALLIANCE","Alliance controls Shipwreck Cove!")
    send(game,"HORDE","Horde controls Camp!")
    left,right=1000,900
    local function step(da,db)
        now=now+1
        left,right=left+da,right+db
        O.update(game)
        return O.forecast(game,left,right)
    end
    step(0,0)
    for i=1,200 do
        local result,eta=step(2,1)
        if i<8 then assert(not result)
        else assert(result=="Win" and eta==500-i,"Darkspear forecast at "..i) end
    end
    game.team=0
    assert(O.forecast(game,left,right)=="Loss")
    for i=1,20 do
        local result,eta=step(0,0)
        assert(result=="Loss" and eta==300)
    end
    assert(not step(0,0))
    for i=1,25 do assert((step(2,1)~=nil)==(i>=9)) end
    local result,eta=step(2,1)
    assert(result=="Loss" and eta==274)
    -- A frozen scoring faction matters even if its opponent still gains points.
    for i=1,21 do step(2,0) end
    assert(not O.forecast(game,left,right))
    send(game,"ALLIANCE","Alliance controls Camp!")
    for i=1,26 do step(2,0) end
    assert(O.forecast(game,left,right)=="Loss")
    now,left,right=savedTime,savedLeft,savedRight
end
-- Interrupted Darkspear widgets and repeated flag deposits must not
-- force a fresh warm-up while both sides keep their bases and pace.
do
    local savedTime,savedLeft,savedRight=now,left,right
    local game={map=di.map,opening=true,team=1}
    send(game,"ALLIANCE","Alliance controls Shipwreck Cove!")
    send(game,"HORDE","Horde controls Camp!")
    for i=0,90 do
        now=now+1
        left,right=500+2*i+100*math.floor(i/15),500+i+60*math.floor(i/18)
        if i%15==0 or i%18==0 then
            local a,b=left,right
            if i%15==0 and i>0 then left=left-100 end
            if i%18==0 and i>0 then right=right-60 end
            O.update(game)
            left,right=a,b
        end
        if i%13==0 and i>0 then
            local a=left
            left=secret
            O.update(game)
            assert(not O.forecast(game,a,right))
            left=a
        end
        O.update(game)
        local result,eta=O.forecast(game,left,right)
        if i>=8 then assert(result=="Win" and eta==(2000-left)/2,"Darkspear interruption at "..i) end
    end
    -- A full missed second should pause the forecast, then recover.
    local previous=left
    now=now+1
    left=secret
    O.update(game)
    assert(not O.forecast(game,previous,right))
    now,left,right=now+1,previous+4,right+2
    O.update(game)
    assert(select(2,O.forecast(game,left,right))==(2000-left)/2)
    local valid=game.bars
    left=left-100
    O.update(game)
    assert(game.bars==valid and not O.forecast(game,left+100,right))
    now=now+7
    left=left+114
    O.update(game)
    assert(not O.forecast(game,left,right))
    for i=1,8 do
        now,left,right=now+1,left+2,right+1
        O.update(game)
    end
    assert(O.forecast(game,left,right)=="Win")
    send(game,"HORDE","Horde controls Shipwreck Cove!")
    O.update(game)
    assert(not O.forecast(game,left,right))
    now,left,right=savedTime,savedLeft,savedRight
end
-- Late entry: a loading zero and a partial first tick are not scoring history.
do
    local savedTime,savedLeft,savedRight=now,left,right
    local function step(game,a,b)
        now=now+1
        left,right=a,b
        O.update(game)
        return O.forecast(game,a,b)
    end
    local game={map=ab.map,at=now,duration=720,team=1}
    for _,name in ipairs({"Stables","Blacksmith","Gold Mine"}) do send(game,"ALLIANCE","Alliance controls "..name.."!") end
    for _,name in ipairs({"Farm","Lumber Mill"}) do send(game,"HORDE","Horde controls "..name.."!") end
    assert(not step(game,0,0) and game.joinedLate and not game.bars)
    local result,eta=step(game,1320,1880)
    assert(result=="Loss" and eta==108)
    game.team=0
    assert(step(game,1320,1880)=="Win")

    -- Equal ten-second tick rates. Alliance scores one second after joining,
    -- Horde ten seconds after joining. Horde reaches 2,000 at second 300.
    game={map=di.map,at=now,duration=720,team=1}
    for _,name in ipairs({"Shipwreck Cove","Camp"}) do send(game,"ALLIANCE","Alliance controls "..name.."!") end
    for _,name in ipairs({"Abandoned Tower","Ruins"}) do send(game,"HORDE","Horde controls "..name.."!") end
    for i=0,105 do
        local a=1650+10*math.floor((i+9)/10)
        local b=1700+10*math.floor(i/10)
        result,eta=step(game,a,b)
        if i<25 then assert(not result)
        else
            assert(result=="Loss" and eta==300-i,"Offset ticks at "..i)
            game.team=0
            assert(O.forecast(game,a,b)=="Win")
            game.team=1
        end
    end
    game={map=di.map,at=now,duration=720,team=1}
    for i=0,85 do assert(not step(game,1400+2*i,1500)) end
    for i=1,30 do result,eta=step(game,1570+2*i,1500+i) end
    assert(result=="Win" and eta==185)
    for i=1,21 do result=step(game,1630+2*i,1530) end
    assert(not result)
    now,left,right=savedTime,savedLeft,savedRight
end
local wg={map="Warsong Gulch"}
send(wg,"HORDE","The Alliance flag was picked up by Test!")
assert(wg.nodes[1].state=="Carried")
send(wg,"NEUTRAL","The Alliance flag was returned to its base!")
assert(wg.nodes[1].state=="Home")
do
    local game={map=wg.map,opening=true}
    O.update(game)
    assert(game.bars=="0 / 0")
    for i=1,2 do send(game,"ALLIANCE","Scout captured the Horde flag!") end
    O.update(game)
    assert(game.bars=="1 / 0")
    assert(game.nodes[1].state=="Home" and not game.nodes[1].ends)
    assert(game.nodes[2].state=="Resetting" and game.nodes[2].ends==time()+14)
    send(game,"NEUTRAL","The flags are now placed at their bases.")
    send(game,"HORDE","Scout captured the Alliance flag!")
    assert(game.bars=="1 / 1")
    assert(game.nodes[1].state=="Resetting" and game.nodes[1].ends==time()+14)
    assert(game.nodes[2].state=="Home" and not game.nodes[2].ends)
    local late={map=wg.map,joinedLate=true}
    send(late,"HORDE","Scout captured the Alliance flag!")
    O.update(late)
    assert(not late.bars)
    send(late,"ALLIANCE","Scout picked up the Horde flag!")
    assert(late.nodes[1].state=="Resetting" and late.nodes[1].ends==time()+14)
    assert(late.nodes[2].state=="Carried" and not late.nodes[2].ends)
    send(late,"NEUTRAL","The Alliance flag has respawned!")
    assert(late.nodes[1].state=="Home" and not late.nodes[1].ends and late.nodes[2].state=="Carried")
    local center={map="Darkspear Islands",opening=true}
    local saved=now
    send(center,"HORDE","Scout captured the flag!")
    local flag=center.nodes[5]
    assert(flag.ends==time()+25)
    now=now+21
    send(center,"NEUTRAL","The flag has been reset.")
    assert(flag.state=="Home" and not flag.ends)
    send(center,"ALLIANCE","Scout captured the flag!")
    now=now+31
    O.update(center)
    assert(flag.state=="Unknown" and not flag.ends)
    now=saved
end
bg=false; P.tick()
-- Joining mid-match can yield a zero clock, then a late score before icons settle.
do
    local manager,oldElapsed,view,poi=C_UIWidgetManager,elapsed,P.view,C_AreaPoiInfo
    local bar={shownState=1,leftBarValue=0,rightBarValue=0,leftBarMax=2000}
    local pair={shownState=0}
    local icons={shownState=1,leftIcons={{iconState=1}},rightIcons={}}
    C_UIWidgetManager={GetTopCenterWidgetSetID=const(1),GetAllWidgetsBySetID=const({{widgetID=1}}),
        GetDoubleStatusBarWidgetVisualizationInfo=const(bar),
        GetDoubleIconAndTextWidgetVisualizationInfo=const(pair),
        GetDoubleStateIconRowVisualizationInfo=const(icons)}
    -- Widgets can arrive before the first tick builds the objective rows.
    P.d.live={map="Arathi Basin",at=now,events={},team=1,opening=true,waiting=true,duration=0}
    icons.leftIcons[1].state1Tooltip="Stables"
    pair.shownState,pair.leftText,pair.rightText=1,"520","630"
    event("UPDATE_UI_WIDGET",{widgetID=1})
    assert(P.d.live.bars=="520 / 630" and P.d.live.nodes[1].state=="Alliance")
    for _,map in ipairs({"Arathi Basin","Darkspear Islands","Warsong Gulch","Alterac Valley"}) do
        local game={map=map,at=now,events={},team=1,opening=true,waiting=true,duration=0}
        P.d.live,P.view=game,2
        bar.shownState,pair.shownState=0,0
        O.update(game)
        elapsed=720
        event("UPDATE_BATTLEFIELD_SCORE")
        assert(game.joinedLate and not game.opening and not game.waiting,map)
        if map=="Alterac Valley" then
            assert(game.nodes[1].state=="Unknown" and game.nodes[5].state=="Unknown")
            C_AreaPoiInfo={GetAreaPOIForMap=const({1,2}),GetAreaPOIInfo=function(_,id)
                if id==1 then return {name="Dun Baldar North",description="Destroyed"} end
                return {name="Iceblood Tower",description="Horde Controlled"}
            end}
            event("UPDATE_BATTLEFIELD_SCORE")
            assert(game.nodes[1].state=="Destroyed" and game.nodes[5].state=="Horde" and shown("1+/4"))
        else
            local wsg=map=="Warsong Gulch"
            if wsg then assert(not game.bars and game.nodes[1].state=="Unknown") end
            icons.leftIcons[1].state1Tooltip=game.nodes[1].name
            bar.leftBarMax=wsg and 3 or 2000
            bar.shownState,pair.shownState=1,1
            pair.leftText,pair.rightText=wsg and "2" or "1,290",wsg and "1" or "1,840"
            event("UPDATE_BATTLEFIELD_SCORE")
            local score=wsg and "2 / 1" or "1290 / 1840"
            assert(game.bars==score,map)
            if not wsg then assert(game.nodes[1].state=="Alliance") end
            P.view=1
            pair.shownState=0
            event("UPDATE_UI_WIDGET",{widgetID=1})
            assert(shown(score))
            bar.leftBarValue,bar.rightBarValue=wsg and 2 or 1320,wsg and 2 or 1880
            pair.shownState=1
            event("UPDATE_UI_WIDGET",{widgetID=1})
            assert(shown(wsg and "2 / 2" or "1320 / 1880"))
            bar.leftBarValue,bar.rightBarValue=0,0
        end
    end
    P.d.live=nil
    C_UIWidgetManager,elapsed,P.view,C_AreaPoiInfo=manager,oldElapsed,view,poi
end
-- Recover flags on late entry without replaying pickup messages.
do
    local savedCount,savedPos,savedAuras=GetNumBattlefieldFlagPositions,C_PvP.GetBattlefieldFlagPosition,C_UnitAuras
    local savedTime,savedView,savedLive=now,P.view,P.d.live
    local markers={}
    GetNumBattlefieldFlagPositions=function() return #markers end
    C_PvP.GetBattlefieldFlagPosition=function(i,map)
        if map==123 then return .4,.6,markers[i] end
    end
    local function join(map)
        local m={map=map,at=now,events={},team=1,duration=720,bars=map==wg.map and "1 / 1" or "700 / 500"}
        P.d.live,P.view=m,2
        O.update(m,true)
        assert(m.joinedLate)
        return m
    end
    local function check(m,index,state,color,barColor,sweeps)
        P.render()
        local n=m.nodes[index]
        assert(n.state==state,n.name.." "..n.state)
        local ui=P.hud.ui.pools
        assert(ui.sweeps.used==sweeps,n.name.." sweeps")
        if state=="Carried" then assert(shown("Flag taken") and not shown("Carried")) end
        for _,label in ipairs(ui.text) do
            if label.visible and label.x==42 and label.text==n.name then
                assert(label.rgb==color,n.name)
                for _,bar in ipairs(ui.tex) do
                    if bar.visible and bar.x==42 and bar.y==label.y-22 and bar.drawOrder==-1 then
                        assert(bar.tint==barColor and bar.alpha==(state=="Home" and .5 or 1))
                        return
                    end
                end
            end
        end
        error("Missing flag bar "..n.name)
    end
    local blue,red,white="79bdff","ff879c","ffffff"
    markers={137218,137200}
    local m=join(wg.map)
    check(m,1,"Carried",blue,red,2)
    check(m,2,"Carried",red,blue,2)
    send(m,"NEUTRAL","The Alliance flag was returned to its base!")
    O.update(m,true)
    check(m,1,"Home",blue,white,1)
    markers={}
    m=join(wg.map)
    assert(m.nodes[1].state=="Unknown")
    now=now+5
    O.update(m,true)
    check(m,1,"Home",blue,white,0)
    check(m,2,"Home",red,white,0)
    markers={"HordeFlag"}
    O.update(m,true)
    check(m,2,"Carried",red,blue,1)
    m=join(di.map)
    check(m,5,"Carried",red,red,1)
    markers={137200}
    O.update(m,true)
    check(m,5,"Carried",blue,blue,1)
    markers={}
    O.update(m,true)
    now=now+5
    O.update(m,true)
    check(m,5,"Home",white,white,0)
    GetNumBattlefieldFlagPositions=function() error("unavailable") end
    m=join(di.map)
    now=now+6
    O.update(m,true)
    assert(m.nodes[5].state=="Unknown")
    C_UnitAuras={GetUnitAuraBySpellID=function(unit,id)
        if unit=="player" and (id==1284560 or id==23333) then return {spellId=id} end
    end}
    O.update(m,true)
    check(m,5,"Carried",blue,blue,1)
    m=join(wg.map)
    check(m,2,"Carried",red,blue,1)
    m.markers={{name="Alliance flag",description="At base"}}
    O.update(m,true)
    check(m,1,"Home",blue,white,1)
    C_UnitAuras=nil
    local oldRow=C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo
    local icon={iconState=2,state1Tooltip="Center flag at base",state2Tooltip="Center flag carried by Scout"}
    C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo=const({shownState=1,rightIcons={icon}})
    m=join(di.map)
    O.update(m,false,{[12]=true})
    check(m,5,"Carried",red,red,1)
    icon.iconState=1
    O.update(m,false,{[12]=true})
    check(m,5,"Home",white,white,0)
    C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo=oldRow
    GetNumBattlefieldFlagPositions,C_PvP.GetBattlefieldFlagPosition,C_UnitAuras=savedCount,savedPos,savedAuras
    now,P.view,P.d.live=savedTime,savedView,savedLive
end
-- A missed defense and a stale Mine owner, as in the 30 / 240 screenshot.
local live={map="Arathi Basin",at=now,events={},team=1}
P.d.live=live
send(live,"ALLIANCE","Someone has assaulted the Stables!")
send(live,"ALLIANCE","The Alliance has taken the Gold Mine!")
local manager=C_UIWidgetManager
do
    local widgets,bar,single=manager.GetAllWidgetsBySetID,manager.GetDoubleStatusBarWidgetVisualizationInfo,manager.GetIconAndTextWidgetVisualizationInfo
    manager.GetAllWidgetsBySetID=const({{widgetID=1},{widgetID=2}})
    manager.GetDoubleStatusBarWidgetVisualizationInfo=const({shownState=1,leftBarValue=1,rightBarValue=0,leftBarMax=2000})
    manager.GetIconAndTextWidgetVisualizationInfo=function(id)
        return {shownState=1,text=id==1 and "Alliance 2/3" or "Horde 1 / 3"}
    end
    local a,h=O.scores(wg)
    assert(a==2 and h==1)
    manager.GetAllWidgetsBySetID,manager.GetDoubleStatusBarWidgetVisualizationInfo,manager.GetIconAndTextWidgetVisualizationInfo=widgets,bar,single
end
manager.GetAllWidgetsBySetID=const({{widgetID=1},{widgetID=2}})
manager.GetDoubleStateIconRowVisualizationInfo=function(id)
    if id==2 then return {shownState=1,leftIcons={{iconState=1,state1Tooltip="Stables"}},
        rightIcons={{iconState=1,state1Tooltip="Gold Mine"},{iconState=2,state2Tooltip="Farm"}}} end
end
left,right=30,240
event("UPDATE_UI_WIDGET",{widgetID=2})
assert(live.nodes[1].state=="Alliance" and not live.nodes[1].ends)
assert(live.nodes[4].state=="Horde" and live.nodes[5].side=="Horde")
now=now+3
live.markers={{name="Gold Mine",state="Alliance"}}
O.update(live,true)
assert(live.bars=="30 / 240" and live.nodes[4].state=="Horde")
manager.GetDoubleStateIconRowVisualizationInfo=nil
local oldPoi=C_AreaPoiInfo.GetAreaPOIInfo
send(live,"HORDE","Someone has assaulted the Stables!")
live.poiOffset=0 -- alternate icon layout
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Stables",textureIndex=18})
now=now+2
do
    local oldCoords,oldTexture=GetPOITextureCoords,C_Texture
    GetPOITextureCoords=function(i) if i==18 then return .25,.5,.75,1 end end
    event("AREA_POIS_UPDATED")
    local h={mode="Objectives"}
    O.describe(nil,live,h)
    local icon=h.nodes[1].icon
    assert(icon.file=="Interface\\Minimap\\POIIcons" and icon.uv[1]==.25 and icon.uv[4]==1)
    local ui=P.UI.canvas(CreateFrame())
    ui:begin()
    local t=ui:icon(icon,6,6,15,"blue")
    assert(t.texturePath==icon.file and t.uv[3]==.75 and t.tint=="ffffff")
    C_Texture={GetAtlasInfo=function(name) if name=="test-stable" then return {} end end}
    local atlas=P.UI.mapIcon("test-stable",18)
    assert(atlas.atlas=="test-stable" and not atlas.file)
    assert(not P.UI.mapIcon("missing",900))
    ui:finish()
    GetPOITextureCoords,C_Texture=oldCoords,oldTexture
    event("AREA_POIS_UPDATED")
    O.describe(nil,live,h)
    assert(h.nodes[1].icon=="Stable")
end
-- Forever exposes POI coordinates on C_Minimap. Encode the index in the
-- first coordinate so we can check the chosen tile without shipping game art.
do
    local oldMinimap,oldTexture=C_Minimap,C_Texture
    local calls=0
    C_Minimap={GetPOITextureCoords=function(index)
        calls=calls+1
        return index/256,(index+1)/256,0,1
    end}
    local function check(match,tiles)
        local h={mode="Objectives"}
        O.describe(nil,match,h)
        for i,tile in ipairs(tiles) do
            local icon=h.nodes[i].icon
            assert(icon.file=="Interface\\Minimap\\POIIcons" and icon.uv[1]*256==tile,h.nodes[i].name)
        end
    end
    event("AREA_POIS_UPDATED")
    check(live,{18}) -- the live marker overrides the default Stables tile
    local function preview(map,tiles)
        local match={map=map,duration=720,events={}}
        O.preview(match,true)
        check(match,tiles)
        local before=calls
        check(match,tiles)
        assert(calls==before)
        local ui=P.UI.canvas(CreateFrame())
        ui.panelWidth,ui.readOnly=368,true
        ui:begin()
        O.draw(ui,match,0,false)
        ui:finish()
        local rendered={}
        for _,t in ipairs(ui.pools.tex) do
            if t.visible and t.texturePath=="Interface\\Minimap\\POIIcons" then
                local tile=t.uv[1]*256
                rendered[tile]=(rendered[tile] or 0)+1
                assert(t.tint=="ffffff")
            end
        end
        if map=="Alterac Valley" then
            assert(rendered[55]==4 and rendered[9] and rendered[12] and rendered[8])
        else
            for i,tile in ipairs(tiles) do
                assert(rendered[tile]==(i==5 and map=="Darkspear Islands" and 1 or 2),map.." "..tile)
            end
        end
        return match
    end
    local basin=preview("Arathi Basin",{38,28,24,18,35})
    basin.nodes[1].state,basin.nodes[1].side="Contested","Alliance"
    basin.nodes[2].state="Neutral"
    check(basin,{37,26})
    local isles=preview("Darkspear Islands",{148,151,33,219,45})
    assert(O.pointIndex("Isles",nil,8774)==5)
    for _,node in ipairs(isles.nodes) do node.state,node.side="Neutral",nil end
    check(isles,{145,150,31,217,45})
    preview("Alterac Valley",{11,55,12,11,10,9,55,10,15,15,15,4,13,13,13})
    C_Texture={GetAtlasInfo=function(name) if name=="kit-farm" then return {} end end}
    assert(P.UI.mapIcon("farm",31,false,"kit").atlas=="kit-farm")
    assert(P.UI.mapIcon("missing",31,false,"kit").uv[1]==31/256)
    C_Minimap,C_Texture=oldMinimap,oldTexture
    event("AREA_POIS_UPDATED")
end
assert(live.nodes[1].state=="Alliance" and not live.nodes[1].ends)
live.poiOffset=nil
-- Replay Forever's short Mine messages and a texture-only Classic client.
send(live,"NEUTRAL","The Alliance has taken the mine!")
now=now+3
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Gold Mine",textureIndex=17})
event("AREA_POIS_UPDATED")
local gold=live.nodes[4]
assert(live.poiOffset==1 and gold.state=="Alliance" and not gold.ends)
send(live,"HORDE","Someone has assaulted the mine!")
assert(gold.ends==now+60 and gold.side=="Horde")
event("AREA_POIS_UPDATED")
assert(gold.ends==now+60)
now=now+3
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Gold Mine",textureIndex=18})
event("AREA_POIS_UPDATED")
assert(gold.ends==now+57 and gold.side=="Horde")
send(live,"NEUTRAL","The Horde has taken the mine!")
now=now+3
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Gold Mine",textureIndex=18,description="Horde Controlled"})
event("AREA_POIS_UPDATED")
assert(gold.state=="Horde" and not gold.ends)
-- No announcement. A transition starts one timer and a defense stops it.
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Gold Mine",description="Alliance Contested"})
event("AREA_POIS_UPDATED")
assert(gold.ends==now+60 and gold.side=="Alliance")
now=now+8
event("AREA_POIS_UPDATED")
assert(gold.ends==now+52)
send(live,"HORDE","Someone has defended the mine!")
assert(gold.state=="Horde" and not gold.ends)
-- Replay the 21:34 late join. Duration initially reads zero during loading.
do
    local oldIDs=C_AreaPoiInfo.GetAreaPOIForMap
    local lateJoin={map="Arathi Basin",at=now,events={},team=1,waiting=true,opening=true}
    P.d.live=lateJoin
    local names={"Stables","Blacksmith","Lumber Mill","Gold Mine","Farm"}
    local textures={17,24,29,32,39}
    C_AreaPoiInfo.GetAreaPOIForMap=const({1,2,3,4,5})
    C_AreaPoiInfo.GetAreaPOIInfo=function(_,id) return {name=names[id],textureIndex=textures[id]} end
    left,right=1290,1840
    event("AREA_POIS_UPDATED")
    lateJoin.waiting=nil
    lateJoin.duration=1294
    left,right=1320,1880
    now=now+28
    event("AREA_POIS_UPDATED")
    for i,n in ipairs(lateJoin.nodes) do
        assert(n.state==((i==1 or i==4) and "Alliance" or "Horde") and not n.ends)
    end
    local result,seconds=O.forecast(lateJoin,left,right)
    assert(result=="Loss" and seconds==72)
    textures[1]=18
    event("AREA_POIS_UPDATED")
    assert(lateJoin.nodes[1].ends==now+60 and lateJoin.nodes[1].side=="Horde")
    local joining={map="Arathi Basin",opening=true,markers=lateJoin.markers}
    O.markers(joining)
    assert(joining.nodes[1].state=="Contested" and not joining.nodes[1].ends)
    assert(not O.forecast(joining,left,right))
    local restored={map="Arathi Basin",nodes=lateJoin.nodes}
    local real=restored.nodes[2]
    send(lateJoin,"ALLIANCE","Someone has assaulted the blacksmith!")
    O.markers(restored)
    assert(not restored.nodes[1].ends and real.ends==now+60)
    textures={18,25,30,33,40}
    P.d.live={map="Arathi Basin",at=now,events={},team=1,opening=true}
    event("AREA_POIS_UPDATED")
    for i,n in ipairs(P.d.live.nodes) do
        assert(n.state==((i==1 or i==4) and "Alliance" or "Horde") and not n.ends)
    end
    textures={16,21,26,31,36}
    left,right=0,0
    local start={map="Arathi Basin",at=now,events={},team=1,waiting=true,duration=0}
    P.d.live=start
    event("AREA_POIS_UPDATED")
    assert(start.poiOffset==0)
    for _,n in ipairs(start.nodes) do assert(n.state=="Neutral" and not n.side and not n.ends) end
    start.waiting=nil
    start.duration=12
    send(start,"HORDE","Someone claims the farm!")
    event("AREA_POIS_UPDATED")
    assert(start.nodes[5].side=="Horde" and start.nodes[5].ends==now+60)
    for i=1,4 do assert(start.nodes[i].state=="Neutral" and not start.nodes[i].side) end
    C_AreaPoiInfo.GetAreaPOIForMap=oldIDs
end
C_AreaPoiInfo.GetAreaPOIInfo=oldPoi
P.d.live=nil
do
    local opening={map="Arathi Basin",at=now,events={},waiting=true,bars="0 / 0",
        markers={{name="Farm",state="Contested",side="Horde"}}}
    P.d.live=opening
    O.markers(opening)
    for view=2,3 do
        P.view=view; P.render()
        assert(shown("Farm") and not shown("Contested") and not shown("Neutral"))
    end
    opening.waiting=nil
    opening.duration=10
    P.render()
    assert(not shown("Contested"))
    send(opening,"HORDE","Someone claims the farm!")
    P.render()
    assert(shown("01:00"))
    P.d.live=nil
end
do
    cmd("settings")
    P.model.settings(2)
    assert(not P.cfg.ringHover)
    P.setting("Open wheel on hover")
    assert(P.cfg.ringHover)
    P.setting("Open wheel on hover")
    P.model.settings(3)
    do
        local oldSound=PlaySoundFile
        local played={}
        PlaySoundFile=function(path,channel)
            assert(channel=="SFX" and path:find("Media\\Pings\\",1,true))
            played[#played+1]=path:match("([^\\]+)$")
            return true
        end
        local press=P.setting
        local cfg=P.cfg
        assert(P.announcementsMuted())
        cfg.playerVoice,cfg.gameVoice,cfg.voiceVolume=true,false,50
        cfg.mutedVoiceLines={obsolete=true}
        P.initPings()
        assert(cfg.playerPing and not cfg.gamePing and cfg.pingVolume==50 and not cfg.mutedVoiceLines)
        P.refresh()
        local m={map="Arathi Basin",opening=true,events={}}
        P.d.live=m
        P.objectives.report(m,"ST 3 incoming","Scout")
        P.objectives.message(m,"CHAT_MSG_BG_SYSTEM_HORDE","Stables is under attack!")
        assert(#played==1 and played[1]=="50.ogg")
        press("Game objective updates")
        for i=1,2 do P.objectives.message(m,"CHAT_MSG_BG_SYSTEM_NEUTRAL","The battle has begun!") end
        assert(#played==2)
        press("Ping sound")
        P.objectives.report(m,"Farm 3 incoming","Scout")
        assert(#played==2 and P.announcementsMuted())
        press("Ping sound")
        local function setVolume(n)
            for i=1,4 do
                if cfg.pingVolume==n then return end
                press("Ping volume",cfg.pingVolume>n and "RightButton" or "LeftButton")
            end
            assert(cfg.pingVolume==n)
        end
        for _,n in ipairs({25,50,75,100}) do
            setVolume(n)
            press("Play ping")
            assert(played[#played]==n..(n==100 and ".wav" or ".ogg"))
        end
        press("Ping volume")
        assert(cfg.pingVolume==0)
        P.objectives.report(m,"Farm 3 incoming","Scout")
        assert(#played==6)
        press("Ping sound")
        assert(cfg.pingVolume==100)
        assert(P.pingStyle()=="Original")
        for _,style in ipairs({{"Boosted","Boost"},{"Double Ping","Double"},{"Rising Ping","Rising"}}) do
            press("Ping style")
            assert(P.pingStyle()==style[1])
            for _,volume in ipairs({25,50,75,100}) do
                setVolume(volume)
                assert(cfg.pingVolume==volume)
                press("Play ping")
                assert(played[#played]==style[2]..volume..".wav")
            end
            for _,category in ipairs({"playerPing","gamePing"}) do
                local before=#played
                P.ping(m,category)
                assert(#played==before+1 and played[#played]==style[2].."100.wav")
            end
        end
        press("Ping style")
        assert(P.pingStyle()=="Original")
        press("Ping style","RightButton")
        assert(P.pingStyle()=="Rising Ping")
        press("Ping style")
        cfg.playerPing,cfg.gamePing=false,false
        P.d.live=nil
        PlaySoundFile=oldSound
    end
    P.model.settings(1)
    P.model.edit(1)
    local L,press=P.layout,P.pressEditor
    local sample=L.frames[1]
    local function sampleShown(text,frame)
        for _,l in ipairs((frame or sample).ui.pools.text) do
            if l.visible and l.text==text then return true end
        end
    end
    local states={"Waiting","Estimated","Countdown","Starting","Small","Score","Objectives","Battle Alerts","AFK","Inactive","Win","Loss","Partial","Unknown"}
    for j,map in ipairs({"Arathi Basin","Alterac Valley","Warsong Gulch","Darkspear Islands"}) do
        for i,label in ipairs({"Waiting","Est. 01:00","00:45","00:08",false,false,false,"Battle Alerts","AFK est. 00:45","PvP! 00:20","Win","Loss","Partial","Unknown"}) do
            local remembered=P.cfg.bgView
            press(states[i])
            assert(L.state==states[i] and P.cfg.bgView==remembered)
            assert(not P.window:IsShown() and not P.hud:IsShown() and sample:IsShown() and not P.preview)
            assert(not sampleShown("Battle Alerts") and sampleShown("Battle Alerts",L.frames[2]),map)
            assert(L.frames[3]:IsShown() and L.frames[2]:IsShown(),map)
            if states[i]=="Objectives" then
                local chat
                for _,tex in ipairs(sample.ui.pools.tex) do
                    if tex.visible and tex.texturePath:find("Chat.tga",1,true) then chat=true end
                end
                assert(chat,map)
            end
            assert(L.match.map==map and (not label or sampleShown(label,i==8 and L.frames[2] or sample)),map.." "..tostring(label))
            local centered=false
            for _,t in ipairs(sample.ui.pools.tex) do
                if t.visible and t.width==1 and t.height==14 and t.x==O.hudWidth/2 then centered=true end
            end
            assert(centered,"Missing centered HUD divider")
            assert(L.view==(i==5 and 1 or i==6 and 4 or i>=11 and 3 or 2))
            if i==6 or i==7 then
                local divider=false
                for _,t in ipairs(sample.ui.pools.tex) do
                    if t.visible and t.width==O.hudWidth-24 and t.height==1 then divider=true end
                end
                assert(divider==(i==7),map.." score divider")
            end
            if i>=5 and i<=7 then
                local resource=j==1 or j==4
                local eta,guidance=false,false
                for _,l in ipairs(sample.ui.pools.text) do
                    if l.visible and type(l.text)=="string" then
                        if l.text:match("^Est%. %d+:%d+ left$") then eta=true end
                        if l.text:find("to win at this score") then guidance=true end
                    end
                end
                assert(eta==(resource and i==5),map.." compact estimate")
                assert(guidance==(resource and i~=5),map.." base target")
                assert((not not sampleShown("Estimate"))==(resource and i~=5),map)
            end
            if i==6 then
                assert(sampleShown("Alliance") and sampleShown("Horde"))
                for _,l in ipairs(sample.ui.pools.text) do
                    if l.visible then assert(l.text~=L.match.nodes[1].name and l.text~="Bunkers") end
                end
            end
            if i>=11 then
                assert(sampleShown("Healing") and sampleShown("Damage") and sampleShown("Deaths") and sampleShown("KB") and sampleShown("HK"))
                local damage,healing=buttons["124,820"],buttons["12,460"]
                assert(damage.font==13 and healing.font==13 and damage.y==healing.y)
                assert(buttons["8"].rgb=="ff994d")
                assert(damage.rgb=="83bfff" and healing.rgb=="60e8c1")
                assert(damage.y==buttons.Damage.y and buttons.Damage.y==buttons.Healing.y)
                assert(damage.x+damage.width<healing.x and healing.x+healing.width-damage.x-damage.width==174)
                assert(not sampleShown("On this map") and not sampleShown("Weekly rank points"))
            end
        end
        press(({"Alterac Valley","Warsong Gulch","Darkspear Islands","Arathi Basin"})[j])
    end
    press("Cancel")
    assert(not L.draft and P.window:IsShown())
    P.cfg.showAnnouncements=false
    cmd("edit")
    press("Battle Alerts")
    assert(sampleShown("Battle Alerts",L.frames[2]) and not P.cfg.showAnnouncements)
    local oldTime=GetTime
    local start=GetTime and GetTime() or time()
    GetTime=function() return start+10 end
    P.render()
    assert(sampleShown("10s",L.frames[2]) and not P.cfg.showAnnouncements)
    GetTime=oldTime
    press("Cancel")
    P.model.settings(2)
    P.setting("Enable Battle Alerts")
    P.model.edit(2)
    press("Separate")
    press("Save")
    assert(not P.announcementPanel:IsShown())
    fixture("ab")
    local function toggleCalls(setting)
        P.model.edit(2)
        press(setting)
        press("Save")
    end
    local panel=P.announcementPanel
    toggleUI()
    P.render()
    assert(not panel:IsShown() and not P.hud:IsShown())
    toggleUI()
    assert(panel.width==272 and not P.cfg.callAttached and panel:IsShown() and not shown("Battle Alerts"))
    P.checkPanelIcon(panel,2)
    assert(panel.ui.pools.text[1].text=="Battle Alerts" and panel.ui.pools.text.used==16)
    local card=panel.ui.pools.tex[1]
    assert(card.x==0 and card.y==0 and panel.width==card.width and panel.h==card.height)
    assert(panel.ui.pools.text[1].height==28 and panel.ui.pools.text[1].x==34)
    for _,tex in ipairs(panel.ui.pools.tex) do assert(not (tex.visible and tex.height==2)) end
    P.view=1; P.render()
    assert(panel:IsShown() and panel.ui.pools.text.used==16)
    P.view=4; P.render()
    assert(panel:IsShown() and not shown("Battle Alerts"))
    P.view=1; P.render()
    assert(not panel.scripts.OnDragStart and not rawget(panel,"dragBar"))
    P.view=2
    toggleCalls("Attached")
    assert(panel:IsShown() and announcementCount()==5 and panel.x==P.hud)
    P.checkPanelIcon(panel,2)
    local previous=P.cfg.bgView
    P.cfg.bgView=2
    for _,mode in ipairs({1,4,2}) do
        local match,view=P.d.live,P.view
        cmd("edit")
        assert(L.state=="Objectives")
        press(L.views[mode])
        press("Save")
        assert(P.cfg.bgView==2 and P.view==view and P.d.live==match)
    end
    P.cfg.bgView=previous
    P.d.live=nil
    cmd("live")
    toggleCalls("Separate")
    assert(not panel:IsShown())
    P.d.live={map="Arathi Basin",events={},duration=30,opening=true}
    P.render()
    assert(panel:IsShown() and panel.h==28 and panel.ui.pools.text.used==2 and panel.ui.pools.text[2].text=="0")
    assert(card.x==0 and card.y==0 and panel.width==card.width and panel.h==card.height)
    assert(panel.ui.pools.text[1].height==28 and panel.ui.pools.text[1].x==34)
    assert(panel.ui.pools.text[1].text=="Battle Alerts")
    P.cfg.alertHideEmpty=true
    P.render()
    assert(not panel:IsShown())
    P.cfg.alertHideEmpty=false
    P.render()
    local emptyIcon=panel.ui.pools.hits[1]
    assert(emptyIcon.visible and emptyIcon.tip=="Unmute alert pings")
    emptyIcon.action()
    assert(P.cfg.playerPing and P.cfg.gamePing and not P.announcementsMuted() and emptyIcon.tip=="Mute alert pings")
    emptyIcon.action()
    assert(P.announcementsMuted())
    P.cfg.playerPing,P.cfg.gamePing,P.cfg.announcementsMuted=false,false,false
    event("CHAT_MSG_SYSTEM","A duel has begun.")
    P.render()
    assert(panel.ui.pools.text.used==2 and panel.ui.pools.text[2].text=="0")
    event("CHAT_MSG_BG_SYSTEM_ALLIANCE","The Alliance has taken the Farm!")
    P.render()
    assert(panel.ui.pools.text[2].text=="1" and panel.ui.pools.text[3].text=="Farm" and panel.ui.pools.text[4].text=="Alliance control")
    assert(O.report(P.d.live,"Farm 3 incoming","Scout"))
    P.render()
    assert(panel.ui.pools.text.used==8 and panel.ui.pools.text[2].text=="2" and panel.ui.pools.text[4].text=="3 Incoming")
    local labels=panel.ui.pools.text
    assert(labels[1].font==14 and labels[2].font==13 and labels[3].font==12 and labels[4].font==13 and labels[5].font==11)
    assert(labels[5].x+labels[5].width==labels[2].x+labels[2].width)
    local arrival=GetTime and GetTime() or time()
    GetTime=function() return arrival+9.9 end; P.render()
    assert(panel.ui.pools.text.used==8 and panel.ui.pools.text[2].text=="2")
    GetTime=function() return arrival+10 end; P.render()
    GetTime=oldTime
    assert(panel.ui.pools.text.used==2 and panel.ui.pools.text[2].text=="0")
    cmd("testalert")
    assert(labels[2].text=="1" and labels[3].text=="Farm" and labels[4].text=="3 Incoming")
    P.d.live.result="Win"; P.render()
    assert(not panel:IsShown())
    P.d.live=nil
    GetTime=function() return arrival+10 end
    cmd("testalert")
    assert(panel:IsShown() and labels[3].text=="Farm" and labels[4].text=="3 Incoming")
    GetTime=function() return arrival+20 end
    P.render()
    assert(not panel:IsShown() and not P.d.live)
    GetTime=oldTime
    cmd("edit")
    L.state="Waiting"
    L.refresh()
    assert(L.frames[2]:IsShown() and L.frames[2].height>22 and L.frames[3]:IsShown() and not panel:IsShown())
    press("Cancel")
    assert(not panel:IsShown())
    cmd("settings")
end
for _,sample in ipairs({{"wsg","2/3","1/3"},{"di","1100","980"},{"ab","1240","980"}}) do
    fixture(sample[1])
    P.view=1; P.render()
    assert(shown(P.d.live.bars))
    for mode=2,3 do
        P.view=mode; P.render()
        assert(not shown(P.d.live.bars) and not shown("Flag control"))
        assert(shown("Alliance") and shown("Horde") and shown(sample[2]) and shown(sample[3]))
    end
    cmd("live")
end
local saved=P.cfg.bgView
fixture("ab")
local function switch(button)
    for _,h in ipairs(P.hud.ui.pools.hits) do
        if h.visible and h.x==306 then h.scripts.OnClick(h,button); return end
    end
    error("Missing view control")
end
local fullHeight=P.hud.h
assert(not shown("First to 2,000") and not shown(P.d.live.bars) and shown("1240"))
assert(P.view==2 and shown("Stables") and shown("00:28") and not shown("Damage"))
assert(not shown("First to 2,000") and not shown(P.d.live.bars) and shown("1240"))
assert(buttons.Estimate.y<buttons.Alliance.y and buttons.Estimate.y>buttons.Stables.y)
switch("LeftButton"); assert(P.view==1 and alertShown("Battle Alerts") and not shown("Estimate"))
assert(shown("Est. 07:36 left") and not shown("Hold 3 bases to win at this score"))
switch("RightButton"); assert(P.view==4 and P.cfg.bgView==4 and P.hud.h>74 and P.hud.h<fullHeight)
assert(shown("1240") and shown("980") and not shown("Stables") and shown("Estimate") and shown("Win  07:36") and alertShown("Battle Alerts"))
switch("LeftButton"); assert(P.view==2 and P.hud.h==fullHeight)
switch("RightButton"); assert(P.view==1)
switch("LeftButton"); assert(P.view==4)
switch("LeftButton"); assert(P.view==2 and not shown("Damage"))
assert(P.cfg.bgView==2)
do
    local L=P.layout
    L.rememberView("Warsong Gulch",4)
    L.rememberView("Alterac Valley",1)
    assert(L.viewFor("Warsong Gulch")==4 and L.viewFor("Alterac Valley")==1 and L.viewFor("Arathi Basin")==2)
end
P.cfg.mapViews=nil
P.cfg.bgView=saved
P.d.live=nil
cmd("live")
-- Simulated time and chat. No live chat calls.
local t,scheduled,messages=0,{},{}
GetTime=function() return t end
C_Timer.After=function(delay,fn) table.insert(scheduled,{at=t+delay,fn=fn}) end
local function advance(dt)
    t=t+dt
    for _,job in ipairs(scheduled) do
        if not job.done and job.at<=t then job.done=true; job.fn() end
    end
end
C_ChatInfo={SendChatMessage=function(text,channel)
    assert(channel=="INSTANCE_CHAT")
    messages[#messages+1]=text
end}
local function press(name,btn)
    for _,h in ipairs(P.hud.ui.pools.hits) do
        if h.visible and type(h.tip)=="string" and h.tip:find(name.." (",1,true) and rawget(h,"action") then
            h.scripts.OnClick(h,btn or "LeftButton")
            return
        end
    end
    error("No callout control for "..name)
end
fixture("ab")
assert(shown("1240") and shown("980") and shown("Win  07:36"))
assert(announcementCount()==5 and alertShown("10s") and alertShown("9s") and alertShown("8s") and alertShown("7s") and alertShown("6s"))
assert(alertShown("Battle Alerts") and alertShown("Battle started") and shown("Estimate"))
assert(not alertShown("5 active") and not alertShown("Kira") and not alertShown("Thorn"))
assert(alertShown("On my way") and alertShown("Battle started") and alertShown("Attack"))
advance(6); P.render()
assert(announcementCount()==4 and not alertShown("Rowan") and alertShown("4s"))
advance(3); P.render()
assert(announcementCount()==1 and alertShown("1s") and alertShown("3 Incoming"))
advance(1); P.render()
for _,mode in ipairs({1,4,2}) do
    P.view=mode
    P.render()
    assert(alertShown("Battle Alerts") and announcementCount()==0 and P.announcementPanel:IsShown())
    local mute
    for _,hit in ipairs(P.announcementPanel.ui.pools.hits) do
        if hit.visible and (hit.tip=="Mute alert pings" or hit.tip=="Unmute alert pings") then mute=hit end
    end
    assert(mute and mute.action)
end
do
    local game,oldPing,n=P.d.live,P.ping,0
    P.ping=function() n=n+1 end
    P.cfg.alertDuration=5
    P.cfg.alertHideEmpty=true
    P.render()
    assert(not alertShown("Battle Alerts"))
    for i=1,10 do assert(O.report(game,"Farm 3 incoming","Scout"..i)) end
    P.render()
    assert(n==1 and announcementCount()==1 and alertShown("3 Incoming"))
    advance(4)
    assert(O.report(game,"inc Farm 3","Scout1"))
    P.render()
    assert(n==1 and announcementCount()==1 and alertShown("5s") and alertShown("3 Incoming"))
    advance(4)
    assert(O.report(game,"Farm 3 incoming","Another scout"))
    P.render()
    assert(n==1 and announcementCount()==1 and alertShown("5s") and alertShown("3 Incoming"))
    advance(4.9)
    P.render()
    assert(alertShown("1s") and announcementCount()==1)
    advance(.1)
    P.render()
    assert(announcementCount()==0 and not shown("Battle Alerts"))
    local sound=P.cfg.playerPing
    P.cfg.showAnnouncements,P.cfg.playerPing=false,true
    assert(O.report(game,"Farm 3 incoming","Scout"))
    assert(O.report(game,"Farm 3 incoming","Other"))
    P.cfg.showAnnouncements,P.cfg.playerPing=true,sound
    P.render()
    assert(n==2 and announcementCount()==0)
    assert(O.report(game,"OMW ST","Scout"))
    advance(4)
    assert(O.report(game,"On my way to Stables","Other"))
    P.render()
    assert(n==3 and announcementCount()==1 and alertShown("On my way") and alertShown("5s"))
    P.cfg.alertDuration=30
    advance(12); P.render()
    assert(announcementCount()==1 and alertShown("18s"))
    assert(O.report(game,"OMW ST","Scout"))
    P.render()
    assert(n==3 and announcementCount()==1 and alertShown("30s"))
    advance(30); P.render()
    assert(announcementCount()==0 and not alertShown("Battle Alerts"))
    P.cfg.alertHideEmpty=false
    P.cfg.alertDuration=nil
    P.ping=oldPing
end
fixture("ab")
assert(announcementCount()==5)
P.cfg.showAnnouncements=false
fixture("ab")
assert(not alertShown("Battle Alerts"))
P.cfg.showAnnouncements=true
P.d.live=nil
cmd("live")
bg=true
local function simulateMatch(code)
    P.d.live=nil
    local announcements=P.cfg.showAnnouncements
    P.cfg.showAnnouncements=false
    fixture(code)
    P.cfg.showAnnouncements=announcements
end
-- Simulate protected frames. Only verify macro attributes, never run chat.
local create=CreateFrame
local choices,launchers,reports={},{},{}
local modal
local locked=false
RegisterStateDriver=function(frame,key,condition)
    assert(not locked and key=="visibility" and condition=="[combat] hide; show")
    frame.hideInCombat=true
end
function widget:Enable() assert(not locked); self.enabled=true end
function widget:Disable() assert(not locked); self.enabled=false end
local function reportClick(b,button)
    assert(b.menu.hideInCombat==true or (b.menu==modal and modal.parent.hideInCombat==true))
    if locked or not b.visible or b.enabled==false then return end
    b.scripts.PreClick(b,button)
    local text=b:GetAttribute("macrotext1")
    assert(b:GetAttribute("type1")=="macro")
    if button=="LeftButton" and text then
        assert(text:sub(1,3)=="/i ")
        messages[#messages+1]=text:sub(4)
    end
    if b.scripts.PostClick then b.scripts.PostClick(b,button,false) end
end
InCombatLockdown=function() return locked end
SecureHandlerWrapScript=function(frame,event,control,body)
    assert(not locked)
    local original=frame.scripts[event]
    frame.scripts[event]=function(button,motion)
        if event~="OnEnter" or motion then
            setfenv(assert(loadstring(body)),{self=frame,control=control,button=button,PlayerInCombat=function() return locked end})()
        end
        if original then original(button,motion) end
    end
end
function widget:SetFrameRef(key,target) self[key]=target end
function widget:GetFrameRef(key) return self[key] end
function widget:GetAttribute(key) return rawget(self,key) end
function widget:SetAttribute(key,val)
    assert(not locked)
    self[key]=val
end
function widget:GetLeft() return 100 end
function widget:GetTop() return 700 end
function widget:GetEffectiveScale() return 1 end
CreateFrame=function(kind,name,parent,template)
    local f=create(kind,name)
    f.template=template
    if kind=="Frame" and parent and parent.hideInCombat==true then modal=f; f.parent=parent end
    if template=="SecureActionButtonTemplate" then
        f.menu=parent
        if parent==modal then return f end
        if parent.hideInCombat==true then reports[#reports+1]=f else choices[#choices+1]=f end
    end
    if template=="SecureHandlerClickTemplate" then launchers[#launchers+1]=f end
    return f
end
P.d.live=nil
do
    local output,previous=nil,print
    print=function(line) output=line end
    cmd("test ab")
    print=previous
    assert(output:match("^/pvpa%s") and output:find("minimap",1,true))
end
assert(not P.d.live and not P.preview and not P.layout.draft and #choices==0)
cmd("edit")
assert(P.layout.frames[1]:IsShown() and #choices==0 and not P.hud:IsShown())
cmd("edit")
do
    local hint="Click an objective timer to announce it in chat"
    local function timerIcon(asset)
        for _,tex in ipairs(P.hud.ui.pools.tex) do
            if tex.visible and tex.texturePath:find(asset..".tga",1,true) then return true end
        end
    end
    local function timerHit()
        for _,h in ipairs(reports) do
            if h.visible and h.width==19 and h.tip=="Click to announce timer in instance chat" then return h end
        end
    end
    assert(#messages==0)
    simulateMatch("ab")
    assert(not shown(hint) and timerIcon("Chat"))
    locked=true
    event("PLAYER_REGEN_DISABLED")
    assert(not shown(hint) and timerIcon("Chat"))
    locked=false
    event("PLAYER_REGEN_ENABLED")
    local h=assert(timerHit())
    assert(h.type1=="macro" and h.macrotext1:find("^/i Lumber Mill contested"))
    assert(h.width==19 and h.height==21 and h.reportGlow.width==344 and h.reportGlow.height==26)
    assert(h:GetFrameLevel()>launchers[3].defense.row:GetFrameLevel())
    local node=P.d.live.nodes[3]
    local ends=node.ends
    node.ends=time()+17
    reportClick(h,"RightButton")
    assert(#messages==0)
    reportClick(h,"LeftButton")
    assert(table.remove(messages)=="Lumber Mill contested by Horde - 00:17 remaining")
    assert(h.macrotext1=="/i Lumber Mill contested by Horde - 00:17 remaining")
    local msg=h.macrotext1:sub(4)
    O.echo(P.d.live,msg,"Other")
    O.echo(P.d.live,"unrelated",P.guid)
    P.render()
    assert(timerIcon("Chat") and not shown(hint))
    event("CHAT_MSG_INSTANCE_CHAT","Lumber Mill contested by Horde - 00:17 remaining","Player",nil,nil,nil,nil,nil,nil,nil,nil,123,"ID")
    advance(.25)
    assert(not shown(hint) and timerIcon("Check"))
    advance(2)
    P.render()
    assert(timerIcon("Chat") and not shown(hint))
    locked=true
    P.render()
    reportClick(h,"LeftButton")
    local function combatTimer()
        for _,hit in ipairs(P.hud.ui.pools.reportHits or {}) do
            if hit.visible and hit.width==19 then
                assert(hit:GetFrameLevel()>launchers[3].defense.row:GetFrameLevel())
                return hit
            end
        end
        error("Missing combat timer")
    end
    local oldChat,drafts=ChatFrameUtil,0
    ChatFrameUtil={OpenChat=function() drafts=drafts+1 end}
    local function restricted()
        P.render()
        local hit=combatTimer()
        assert(hit.tip:find("^Live reports unavailable") and not rawget(hit,"action"))
        hit.scripts.OnClick(hit,"LeftButton")
        assert(#messages==0 and drafts==0)
    end
    restricted() -- Older client without a chat permission check.
    local fallback=false
    for _,row in ipairs(P.hud.ui.pools.hits) do
        if row.visible and row.tip=="Callout wheel unavailable during combat." then
            fallback=true
            assert(not rawget(row,"action"))
            row.scripts.OnClick(row,"LeftButton")
        end
    end
    assert(fallback and drafts==0)
    for _,check in ipairs({const(true),const(nil),const(secret),function() error("unavailable") end}) do
        C_ChatInfo.InChatMessagingLockdown=check
        restricted()
    end
    local send=C_ChatInfo.SendChatMessage
    C_ChatInfo.InChatMessagingLockdown=const(false)
    C_ChatInfo.SendChatMessage=nil
    restricted()
    C_ChatInfo.SendChatMessage=send
    P.render()
    local hit=combatTimer()
    assert(hit.tip==h.tip and rawget(hit,"action"))
    local function click() hit.scripts.OnClick(hit,"LeftButton") end
    C_ChatInfo.InChatMessagingLockdown=const(true)
    click()
    C_ChatInfo.InChatMessagingLockdown=const(false)
    node.ends=time()
    click()
    node.ends=time()+13
    local live=P.d.live
    P.d.live={}
    click()
    P.d.live=live
    live.ended=true
    click()
    live.ended=nil
    locked=false
    click()
    locked=true
    assert(#messages==0 and drafts==0)
    click()
    assert(#messages==1 and table.remove(messages)=="Lumber Mill contested by Horde - 00:13 remaining")
    assert(h.macrotext1=="/i "..msg and timerIcon("Chat"))
    local attempts=0
    C_ChatInfo.SendChatMessage=function() attempts=attempts+1; error("blocked") end
    click()
    click()
    assert(attempts==1)
    restricted()
    C_ChatInfo.SendChatMessage,C_ChatInfo.InChatMessagingLockdown=send,nil
    ChatFrameUtil=oldChat
    locked=false
    node.ends=time()+12
    event("PLAYER_REGEN_ENABLED")
    h=assert(timerHit())
    assert(not hit.visible and #messages==0 and drafts==0)
    assert(h.macrotext1=="/i Lumber Mill contested by Horde - 00:12 remaining")
    node.ends=time()
    reportClick(h,"LeftButton")
    P.render()
    assert(#messages==0 and not timerHit())
    node.ends=ends
    P.render()
end
-- Exercise the modal with real secure attributes, without casting or posting.
do
    local raid,count,class,visible,connected,auras=IsInRaid,GetNumGroupMembers,UnitClass,UnitIsVisible,UnitIsConnected,C_UnitAuras
    local game=P.d.live
    local hidden,alerts=P.cfg.hidden,P.cfg.showAnnouncements
    local original,originalBars=game.startsAt,game.bars
    game.bars="0 / 0"
    local covered={}
    IsInRaid,GetNumGroupMembers=const(true),const(0)
    UnitIsVisible,UnitIsConnected=const(true),const(true)
    C_UnitAuras={GetAuraDataByIndex=function(unit,i)
        if i==1 and covered[unit] then return {name="Prayer of Fortitude"} end
    end}
    local joined=game.at
    game.waiting,game.startsAt,game.estimatedStart=true,nil,nil
    P.cfg.buffReminder,P.cfg.hidden,P.cfg.showAnnouncements=true,true,false
    P.cfg.buffSeconds=nil
    UnitClass=const(nil)
    C_PvP.HasMatchStarted=const(true)
    P.render()
    assert(not modal or not modal:IsShown())
    C_PvP.HasMatchStarted=const(false)
    P.render()
    assert(modal:IsShown() and #messages==0 and modal.strata=="FULLSCREEN_DIALOG")
    -- Only the title moves the modal. Re-layout during the drag must not
    -- replace the cursor position or save it until the mouse is released.
    local drag=modal.title.scripts
    assert(modal.clamped and not modal.scripts.OnDragStart and not P.cfg.buffX)
    modal:SetScale(1)
    function modal:GetTop() return self.top+UIParent:GetHeight()/2 end
    function modal:GetCenter() return self.cx+UIParent:GetWidth()/2 end
    function modal:StartMoving() assert(not locked); self.moving=true end
    function modal:StopMovingOrSizing() assert(not locked and self.moving); self.moving=false end
    drag.OnDragStart()
    modal.cx,modal.top=-128,215
    P.render()
    assert(modal.moving and not P.cfg.buffX)
    drag.OnDragStop()
    assert(not modal.moving and ForeverPvPDB.settings.buffX==-128 and ForeverPvPDB.settings.buffY==215)
    local b,cast=modal.post,modal.cast
    local function label(text)
        for _,l in ipairs(modal.ui.pools.text) do
            if l.visible and l.text==text then return true end
        end
    end
    assert(label("Waiting for gates"))
    assert(b:IsShown() and b.enabled==false and label("Waiting for battleground group"))
    do
        local oldMatch,oldRows=P.teamMatch,P.teamRows
        local side=game.faction or game.team or P.team
        P.teamMatch,P.teamRows=game,{{side=side,class="MAGE"},{side=1-side,class="DRUID"}}
        P.buffReport(game,true)
        P.render()
        assert(label("Arcane Intellect") and label("Check manually") and not cast:IsShown())
        assert(b.macrotext1=="/i Please check buffs: Intellect" and #messages==0)
        P.teamMatch,P.teamRows=oldMatch,oldRows
        P.buffReport(game,true)
        P.render()
    end
    -- Simulate a conflicting activity flag while the native gate timer
    -- and HUD both show a confirmed countdown.
    C_PvP.HasMatchStarted=const(true)
    game.estimateExpired=true
    event("START_TIMER",0,38)
    assert(modal:IsShown() and label("Gates in 38s") and not game.estimateExpired)
    game.bars="10 / 0"
    P.render()
    assert(not modal:IsShown())
    game.bars="0 / 0"
    game.estimatedStart=true
    P.render()
    assert(not modal:IsShown())
    C_PvP.HasMatchStarted=nil
    P.cfg.buffSeconds=10
    P.render()
    assert(not modal:IsShown())
    game.startsAt,game.at,game.estimatedStart=time()+8,time(),true
    P.render()
    assert(modal:IsShown() and label("Est. 8s"))
    assert(label("Do not show again") and label("Post reminder") and not cast:IsShown())
    local caption=buttons["Post reminder"]
    assert(caption.align=="CENTER" and caption.x==modal.width-16-b.width and caption.width==b.width)
    assert(caption.height==b.height and -caption.y==modal.height-14-b.height and label(game.map))
    assert(not b:GetAttribute("macrotext1"))
    local oldSpells,oldBook=C_Spell,C_SpellBook
    C_Spell={GetSpellTexture=function(id) return id+10 end}
    C_SpellBook={IsSpellKnown=function(id) return id==1243 end}
    local playerClass="PRIEST"
    UnitClass=function(unit)
        if unit=="player" then return unit,playerClass end
        if unit=="raid1" or unit=="raid2" then return unit,unit=="raid1" and "PRIEST" or "ROGUE" end
    end
    P.buffReport(game,true)
    P.render()
    assert(b:IsShown() and b.macrotext1=="/i Please buff: Fortitude (2)")
    assert(label("Power Word: Fortitude") and label("2 players missing"))
    assert(modal.ui.pools.item[1].texture==1253)
    assert(cast:IsShown() and cast.type1=="spell" and cast.spell=="Power Word: Fortitude" and cast.unit=="raid1")
    do
        -- Raid metadata can arrive before unit classes, visibility and aura data.
        local info,oldCount,oldVisible,oldConnected=GetRaidRosterInfo,GetNumGroupMembers,UnitIsVisible,UnitIsConnected
        local oldMatch,oldRows=P.teamMatch,P.teamRows
        GetNumGroupMembers=const(5)
        GetRaidRosterInfo=function(i)
            local class=({[3]="MAGE",[4]="PALADIN",[5]=secret})[i]
            return "Ally"..i,0,1,60,nil,class,"",true,false
        end
        UnitIsVisible=function(u) return u~="raid4" and u~="raid5" end
        UnitIsConnected=function(u) if u~="raid3" then return true end end
        local side=game.faction or game.team or P.team
        P.teamMatch,P.teamRows=game,{{side=1-side,class="DRUID"},{side=side,class="PALADIN"}}
        P.buffReport(game,true)
        P.render()
        assert(label("Arcane Intellect") and label("Paladin blessings") and not label("Mark of the Wild"))
        assert(b.macrotext1=="/i Please buff: Fortitude (3), Intellect (2), Blessings (3)")
        P.teamRows[3]={side=side,class="DRUID"}
        P.buffReport(game,true)
        P.render()
        assert(label("Mark of the Wild") and cast.spell=="Power Word: Fortitude")
        assert(b.macrotext1=="/i Please buff: Fortitude (3), Mark (3), Intellect (2), Blessings (3)")
        -- A previous match cannot provide missing classes. A disconnected
        -- paladin on the current scoreboard must not add another blessing.
        P.teamMatch={}
        assert(P.buffReport(game,true)=="Please buff: Fortitude (3), Intellect (2), Blessings (3)")
        P.teamMatch=game
        UnitIsConnected=function(u) return u~="raid4" end
        assert(P.buffReport(game,true)=="Please buff: Fortitude (3), Mark (3), Intellect (2)")
        P.teamMatch,P.teamRows=oldMatch,oldRows
        GetRaidRosterInfo,GetNumGroupMembers,UnitIsVisible,UnitIsConnected=info,oldCount,oldVisible,oldConnected
        P.buffReport(game,true)
        P.render()
    end
    -- A higher learned rank enables the group action with its own range check.
    C_SpellBook.IsSpellKnown=function(id) return id==1243 or id==21564 end
    C_Spell.GetSpellName=function(id) if id==21562 then return "Prayer of Fortitude" end end
    C_Spell.GetSpellInfo=function(name) if name=="Prayer of Fortitude" then return {spellID=21564} end end
    C_Spell.IsSpellInRange=function(name,unit) return name~="Prayer of Fortitude" or unit~="raid1" end
    P.render()
    assert(cast:IsShown() and cast.type1=="spell" and cast.unit=="raid2")
    assert(cast.spell=="Prayer of Fortitude" and label(cast.spell) and modal.ui.pools.item[1].texture==21572)
    assert(not label("Power Word: Fortitude") and label("Group buff • 2 missing"))
    assert(b.macrotext1=="/i Please buff: Fortitude (2)" and #messages==0)
    do
        local index=C_UnitAuras.GetAuraDataByIndex
        C_UnitAuras.GetAuraDataByIndex=function(unit,i)
            if i==1 then return {name=secret,spellId=secret} end
        end
        P.buffReport(game,true)
        P.render()
        assert(label("Buff check") and label("Prayer of Fortitude") and label("Cast on self"))
        assert(b.macrotext1=="/i Please check buffs: Fortitude" and #messages==0)
        assert(cast.unit=="player" and cast.type1=="spell" and not label("Power Word: Fortitude"))
        cast.scripts.PreClick(cast,"LeftButton")
        assert(cast.type1=="spell")
        C_UnitAuras.GetAuraDataByIndex=index
        cast.scripts.PreClick(cast,"LeftButton")
        assert(not cast:GetAttribute("type1"))
        P.render()
        assert(label("Missing buffs") and cast.unit=="raid2")
    end
    cast.scripts.PreClick(cast,"LeftButton")
    assert(cast.type1=="spell" and cast.unit=="raid2")
    -- Losing usability between draw and click must not cast a different spell.
    C_Spell.IsSpellInRange=nil
    C_Spell.IsSpellUsable=const(false)
    cast.scripts.PreClick(cast,"LeftButton")
    assert(not cast:GetAttribute("type1"))
    cast.scripts.PostClick(cast,"LeftButton",false)
    assert(cast.spell=="Power Word: Fortitude" and not label("Prayer of Fortitude"))
    C_Spell.IsSpellUsable=const(true)
    P.render()
    assert(cast.spell=="Prayer of Fortitude" and cast.unit=="raid1")
    cast.scripts.PreClick(cast,"LeftButton")
    assert(cast.type1=="spell" and cast.unit=="raid1")
    covered.raid1=true
    cast.scripts.PreClick(cast,"LeftButton")
    assert(not cast:GetAttribute("type1"))
    cast.scripts.PostClick(cast,"LeftButton",false)
    assert(cast.unit=="raid2" and label("Group buff • 1 missing") and not label("Power Word: Fortitude"))
    playerClass="MAGE"
    P.render()
    assert(not cast:IsShown() and not cast:GetAttribute("unit"))
    covered.raid1=nil
    playerClass="PRIEST"
    P.buffReport(game,true)
    -- A later server deadline moves the window; an imminent one restores it.
    event("START_TIMER",0,20)
    assert(not game.estimatedStart and not b:IsShown() and not rawget(b,"macrotext1"))
    modal.cx,modal.top=nil,nil
    event("START_TIMER",0,7)
    assert(modal.cx==-128 and modal.top==215)
    assert(b:IsShown() and b.macrotext1=="/i Please buff: Fortitude (2)")
    game.at=joined
    reportClick(b,"RightButton")
    assert(#messages==0 and b:IsShown())
    drag.OnDragStart()
    modal.cx,modal.top=22,44
    locked=true
    drag.OnHide()
    P.render()
    reportClick(b,"LeftButton")
    assert(#messages==0)
    locked=false
    P.render()
    assert(not modal.moving and modal.cx==-128 and modal.top==215)
    covered.raid1,covered.raid2=true,true
    reportClick(b,"LeftButton")
    assert(#messages==0 and b:IsShown() and not game.buffChecked)
    assert(b.enabled==false and not cast:IsShown() and label("No buffs missing"))
    assert(not b:GetAttribute("macrotext1"))
    reportClick(b,"LeftButton")
    P.render()
    assert(#messages==0 and b:IsShown() and b.enabled==false)
    covered.raid1,covered.raid2=nil,nil
    P.buffReport(game,true)
    P.render()
    assert(b:IsShown() and b.enabled==true and cast:IsShown())
    assert(b:GetAttribute("macrotext1")=="/i Please buff: Fortitude (2)")
    game.startsAt=time()
    reportClick(b,"LeftButton")
    assert(#messages==0 and not b:IsShown())
    game.startsAt=time()+9
    P.render()
    assert(b:IsShown())
    event("CHAT_MSG_INSTANCE_CHAT_LEADER","Please buff: Fortitude (1)","Leader")
    reportClick(b,"LeftButton")
    assert(#messages==0 and game.buffChecked and not b:IsShown())
    game.buffChecked=nil
    P.render()
    assert(b:IsShown())
    modal.ui.pools.hits[2].action()
    assert(modal:IsShown())
    covered.raid2=true
    reportClick(b,"LeftButton")
    assert(#messages==1 and messages[1]=="Please buff: Fortitude (1)")
    P.render()
    assert(not b:IsShown() and game.buffChecked and not rawget(b,"macrotext1"))
    assert(not P.cfg.buffReminder and not modal:IsShown())
    messages[1]=nil
    cmd("settings")
    P.model.settings(2)
    P.setting("Preview buff reminder")
    assert(modal:IsShown() and label("Preview") and modal.ui.pools.item.used==4)
    assert(label("Prayer of Fortitude") and not label("Power Word: Fortitude"))
    assert(not cast:IsShown() and not b:GetAttribute("macrotext1") and not b.enabled)
    assert(modal.cx==-128 and modal.top==215)
    drag.OnDragStart()
    modal.cx,modal.top=0,120
    drag.OnDragStop()
    modal.ui.pools.hits[1].action()
    assert(not modal:IsShown() and not P.cfg.buffReminder)
    assert(ForeverPvPDB.settings.buffX==0 and ForeverPvPDB.settings.buffY==120)
    modal.cx,modal.top=nil,nil
    cmd("live")
    game.buffChecked=nil
    P.cfg.buffReminder=true
    P.render()
    assert(modal:IsShown() and modal.cx==0 and modal.top==120 and #messages==0)
    C_Spell,C_SpellBook=oldSpells,oldBook
    P.cfg.buffReminder,P.cfg.hidden,P.cfg.showAnnouncements=false,hidden,alerts
    game.waiting,game.startsAt,game.buffChecked,game.bars=nil,original,nil,originalBars
    IsInRaid,GetNumGroupMembers,UnitClass,UnitIsVisible,UnitIsConnected,C_UnitAuras=raid,count,class,visible,connected,auras
    P.render()
end
-- Replay entry with the real clock, HUD and secure reminder together. The
-- client can activate the instance on either side of the gate timer.
do
    local live,view,instance,previous,seconds=P.d.live,P.view,GetInstanceInfo,elapsed,P.cfg.buffSeconds
    local start=now
    GetInstanceInfo=function() return "Darkspear Islands","pvp",nil,nil,nil,nil,nil,2997 end
    P.cfg.buffReminder,P.cfg.buffSeconds=true,nil
    elapsed=0
    -- On entry the match APIs may settle after the instance is active.
    -- Show the on-entry reminder as soon as preparation is confirmed.
    P.d.live=nil
    C_PvP.HasMatchStarted=const(true)
    event("PVP_MATCH_ACTIVE")
    assert(not modal:IsShown())
    C_PvP.HasMatchStarted=const(false)
    event("PLAYER_ENTERING_WORLD")
    assert(shown("Waiting") and modal:IsShown())
    event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The battle will begin in 1 minute.")
    P.tick()
    assert(shown("01:00") and modal:IsShown())
    for _,order in ipairs({"loading","before","after"}) do
        P.d.live=nil
        C_PvP.HasMatchStarted=const(true)
        if order=="loading" then event("START_TIMER",0,40); now=now+2 end
        if order=="before" then event("PVP_MATCH_ACTIVE") end
        if order~="loading" then event("PLAYER_ENTERING_WORLD"); event("START_TIMER",0,38) end
        if order~="before" then event("PVP_MATCH_ACTIVE") end
        assert(shown("00:38") and modal:IsShown() and not alertShown("Battle started"),order)
        now=now+8; P.tick()
        assert(shown("00:30") and modal:IsShown() and alertShown("30s start warning"))
        now=now+30; P.tick()
        assert(shown("00:00") and not modal:IsShown() and alertShown("Battle started"))
        now=now+2; P.tick()
        assert(shown("00:02") and not modal:IsShown())
    end
    P.d.live=nil
    elapsed=180
    event("PVP_MATCH_ACTIVE")
    assert(shown("03:00") and not modal:IsShown() and not alertShown("Battle started"))
    C_PvP.HasMatchStarted=nil
    P.cfg.buffReminder,P.cfg.buffSeconds=false,seconds
    P.d.live,P.view,GetInstanceInfo,elapsed,now=live,view,instance,previous,start
    P.render()
end
assert(#launchers==5 and #choices==70)
assert(P.hud.strata=="LOW" and P.announcementPanel.strata=="LOW")
for _,launcher in ipairs(launchers) do
    assert(launcher.strata=="LOW" and launcher:GetFrameLevel()>P.hud:GetFrameLevel()+1)
    for _,wheel in ipairs({launcher.attack,launcher.defense}) do
        assert(wheel.strata=="LOW" and wheel:GetFrameLevel()>launcher:GetFrameLevel())
    end
end
assert(#reports>0)
for _,report in ipairs(reports) do
    assert(report.menu.strata=="LOW" and report.strata=="LOW")
    assert(report:GetFrameLevel()>P.hud:GetFrameLevel()+1 and report:GetFrameLevel()<choices[1].menu:GetFrameLevel())
end
do
    local live,mode,scale=P.d.live,P.view,P.cfg.scale
    assert(O.callsActive())
    cmd("edit")
    P.pressEditor("Scale")
    P.layout.input:SetText("117")
    P.layout.input.scripts.OnEnterPressed()
    assert(not O.callsActive() and P.layout.window:IsShown())
    assert(not P.hud:IsShown() and P.d.live==live and P.view==mode)
    locked=true
    P.layout.window.scripts.OnEvent(P.layout.window,"PLAYER_REGEN_DISABLED")
    assert(not P.layout.draft and not P.window:IsShown() and P.cfg.scale==scale)
    assert(P.hud:IsShown() and P.d.live==live and P.view==mode)
    cmd("edit")
    assert(not P.layout.draft)
    locked=false
    P.render()
    assert(O.callsActive())
end
do
    local bindings={}
    local function prepare(menu)
        function menu:ClearAllPoints() self.anchor=nil end
        function menu:SetPoint(point,relative,x,y)
            assert(not rawget(self,"anchor") and point=="CENTER" and relative=="$cursor")
            assert((x or 0)==0 and (y or 0)==0)
            self.anchor=relative
        end
        function menu:RegisterAutoHide(delay) self.delay=delay end
        function menu:AddToAutoHide(row) assert(row==self.row and row.width==318) end
        function menu:UnregisterAutoHide() self.delay=nil end
        function menu:ClearBindings() bindings={} end
        function menu:SetBindingClick(priority,key,name,button)
            assert(priority and button=="LeftButton")
            bindings[key]=name
        end
        function menu:Show()
            self.visible=true
            self.anchor="previous"
            setfenv(assert(loadstring(self._onshow)),{self=self})()
            assert(self.anchor=="$cursor" and self.clamped==true)
        end
        function menu:Hide() self.visible=false; setfenv(assert(loadstring(self._onhide)),{self=self})() end
    end
    prepare(choices[1].menu)
    prepare(choices[8].menu)
    local first,second=launchers[1],launchers[2]
    local body=first.defense.row
    assert(body==first.attack.row and body.width+first.width==344 and body.height==26)
    assert(not body.scripts.OnEnter)
    P.cfg.wheelMouseOnly=true
    P.render()
    body.scripts.OnClick("LeftButton")
    assert(first.defense:IsShown() and not next(bindings) and choices[6].shortcut.text=="")
    locked=true
    P.cfg.wheelMouseOnly=false
    P.render()
    assert(first.defense.mouseOnly)
    locked=false
    P.render()
    assert(not first.defense.mouseOnly)
    body.scripts.OnClick("LeftButton")
    assert(bindings.C==choices[6].name)
    choices[7].scripts.OnClick("LeftButton")
    assert(not next(bindings))
    for _,launcher in ipairs({first,second}) do
        function launcher:IsVisible() return self.visible end
        function launcher:IsMouseOver() return true end
    end
    first.scripts.OnEnter(first,true)
    advance(.6)
    locked=true
    first.scripts.OnEnter(first,true)
    assert(not next(bindings))
    locked=false
    P.cfg.ringHover=true
    P.render()
    first.scripts.OnEnter(first,true)
    P.cfg.ringHover=false
    P.render()
    advance(.6)
    assert(not next(bindings) and not first:GetAttribute("ringHover"))
    P.cfg.ringHover=true
    P.render()
    second.scripts.OnEnter(second,true)
    advance(.3)
    second.scripts.OnLeave()
    first.scripts.OnEnter(first,true)
    advance(.25)
    assert(not choices[15].menu.visible and not next(bindings))
    first.scripts.OnLeave()
    first.scripts.OnEnter(first,true)
    advance(.49)
    assert(not next(bindings))
    advance(.02)
    assert(choices[1].menu.delay==0.4)
    for i=1,6 do assert(bindings[("12345C"):sub(i,i)]==choices[i].name) end
    choices[7].scripts.OnClick("RightButton")
    for i=1,6 do assert(bindings[("12345C"):sub(i,i)]==choices[i+7].name) end
    assert(not rawget(choices[14],"macrotext1") and not rawget(choices[14],"type1"))
    choices[13].scripts.OnEnter()
    local center=buttons.Attack
    assert(center.text=="Attack" and choices[13].macrotext1=="/i Attack ST")
    choices[13].scripts.OnLeave()
    assert(center.text=="" and choices[14].caption.text=="Cancel")
    choices[14].scripts.OnClick("LeftButton")
    assert(not next(bindings))
    first.scripts.OnEnter(first,true)
    first.scripts.OnMouseDown()
    setfenv(assert(loadstring(first._onclick)),{self=first,button="RightButton"})()
    assert(bindings.C==choices[13].name)
    choices[14].scripts.OnClick("LeftButton")
    advance(.6)
    assert(not next(bindings))
    first.scripts.OnEnter(first,true)
    first.scripts.OnHide()
    advance(.6)
    assert(not next(bindings))
    first.scripts.OnEnter(first,true)
    locked=true
    advance(.6)
    assert(not next(bindings))
    first.scripts.OnEnter(first,true)
    assert(bindings.C==choices[6].name)
    local attempts=P.metrics.chatAttempts
    choices[7].scripts.OnClick("LeftButton")
    assert(not choices[7].menu.visible and P.metrics.chatAttempts==attempts)
    first.scripts.OnEnter(first,false)
    assert(not next(bindings))
    body.scripts.OnClick("RightButton")
    assert(bindings.C==choices[13].name)
    choices[14].scripts.OnClick("LeftButton")
    assert(not next(bindings))
    locked=false
    P.cfg.ringHover=false
    P.render()
end
for i,name in ipairs({"ST","BS","LM","GM","Farm"}) do
    assert(choices[14*i-13].macrotext1=="/i "..name.." - 1 incoming")
    assert(choices[14*i-8].macrotext1=="/i "..name.." clear")
end
assert(choices[3].menu.width==182 and choices[3].menu.height==182)
for i,caption in ipairs({"1 inc","2 inc","3 inc","4 inc","5+ inc","Clear"}) do
    choices[i].scripts.OnEnter()
    assert(buttons[caption].text==caption)
    choices[i].scripts.OnLeave()
    assert(choices[7].caption.text=="Cancel")
    for j=i+1,7 do
        local a,b=choices[i],choices[j]
        assert(math.abs(a.x-b.x)*2>=a.width+b.width or math.abs(a.y-b.y)*2>=a.height+b.height)
    end
end
for _,width in ipairs({320,441,600,368}) do
    P.cfg.hudWidth=width
    P.place()
    P.render()
    assert(P.hud.width==width and launchers[1].defense.row.width+launchers[1].width==width-24)
    assert(buttons.Stables.font==12)
end
P.cfg.hudWidth=nil
assert(choices[59].macrotext1=="/i Farm - 3 incoming" and choices[59].type1=="macro")
assert(choices[62].macrotext1=="/i Farm clear")
assert(choices[61].macrotext1=="/i Farm - 5+ incoming")
P.cfg.alertDuration=5
advance(6)
cmd("testalert")
assert(not alertShown("You") and alertShown("3 Incoming") and #messages==0 and announcementCount()==1)
advance(6)
choices[59].scripts.PostClick(nil,"LeftButton",false)
advance(.21)
assert(not alertShown("You") and alertShown("3 Incoming") and announcementCount()==1)
event("CHAT_MSG_INSTANCE_CHAT_LEADER","Farm - 3 incoming","Player",nil,nil,nil,nil,nil,nil,nil,nil,123,"ID")
advance(.21)
assert(P.metrics.chatEchoes==1 and not alertShown("You") and announcementCount()==1)
do
    local function alertTooltip(expected,visible)
        local found=false
        for _,h in ipairs(P.announcementPanel.ui.pools.hits) do
            if h.visible and type(h.tip)=="string" then
                assert(not h.tip:find("Scout") and not h.tip:find("BG Defender") and not h.tip:find("You (",1,true))
                if h.tip==expected then found=true end
            end
        end
        assert(found==visible,expected)
    end
    -- A full alert needs no tooltip. If the HUD abbreviates a call, keep its full text.
    alertTooltip("Farm • 3 Incoming",false)
    local call
    for _,l in ipairs(P.announcementPanel.ui.pools.text) do
        if l.visible and l.text=="3 Incoming" then call=l end
    end
    assert(call)
    call.IsTruncated=function(self) return self.text=="3 Incoming" end
    P.render()
    assert(alertShown("3 Inc"))
    alertTooltip("Farm • 3 Incoming",true)
    call.IsTruncated=nil
    P.render()
    event("CHAT_MSG_RAID","BG Defender: Farm - 3 incoming","Scout")
    event("CHAT_MSG_PARTY_LEADER","inc LM 4","Scout")
    event("CHAT_MSG_RAID_WARNING","5 BS incoming","Scout")
    advance(.21)
    alertTooltip("Farm • 3 Incoming",false)
    assert(not alertShown("You") and not alertShown("Scout"))
    assert(announcementCount()==3 and alertShown("3 Incoming") and alertShown("4 Incoming") and alertShown("5 Incoming"))
    local hidden=P.metrics.chatHidden
    event("CHAT_MSG_INSTANCE_CHAT",secret,secret)
    assert(P.metrics.chatHidden==hidden+1)
    advance(6)
end
assert(launchers[5].enemy and not launchers[1].enemy)
local function modeAsset(i)
    return launchers[i].textures[2].texture:match("(%w+)%.tga$")
end
assert(modeAsset(1)=="Gear" and modeAsset(5)=="Battle")
assert(choices[66].macrotext1=="/i Attack Farm - 3 defenders")
assert(choices[69].macrotext1=="/i Attack Farm")
choices[66].scripts.OnEnter()
assert(buttons["3 def"])
choices[66].scripts.OnLeave()
local match=P.d.live
P.cfg.showAnnouncements=false
assert(not O.report(match,"Farm 3 incoming","Scout"))
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Horde is near victory!")
P.render()
assert(not alertShown("Battle Alerts"))
P.cfg.showAnnouncements=true
-- Common addon messages go through the same instance-chat path as typed calls.
event("CHAT_MSG_INSTANCE_CHAT","BG Defender: Farm 3 incoming.","Scout")
advance(.21)
assert(alertShown("3 Incoming"))
event("CHAT_MSG_INSTANCE_CHAT_LEADER","BG Defender: On my way to Farm.","Helper")
advance(.21)
assert(alertShown("3 Incoming") and alertShown("On my way") and not alertShown("Helper"))
event("CHAT_MSG_INSTANCE_CHAT","BG Defender: Farm is safe.","Scout")
advance(.21)
assert(not alertShown("3 Incoming") and alertShown("Clear"))
assert(O.report(match,"3 incoming at Blacksmith (from Lumber Mill)","Scout"))
assert(O.report(match,"SAFE LM","Scout"))
P.render()
assert(alertShown("3 Incoming"))
assert(O.report(match,"All clear at BS","Scout"))
P.render()
assert(not alertShown("3 Incoming") and alertShown("Clear"))
for _,msg in ipairs({"2 INC @ Stables!","INCOMING 3 - Lumber Mill","INC 5+ GM","3 INC BS","[BG Defender] {skull} Help at Farm!","3 ST"}) do
    assert(O.report(match,msg,"Scout"),msg)
end
P.render()
assert(alertShown("Help") and alertShown("5+ Incoming") and announcementCount()==5)
for _,base in ipairs({"ST","LM","GM","BS","Farm"}) do assert(O.report(match,base.." safe","Scout")) end
assert(not O.report(match,"BG Defender: Farm is not safe.","Scout"))
assert(not O.report(match,"3 incoming at nowhere (from Stables)","Scout"))
assert(not O.report(match,"EFC mid","Scout"))
assert(O.report(match,"3 inc st","Kira"))
assert(O.report(match,"GM clear","Thorn"))
assert(O.report(match,"LM - 5+ incoming","Kira"))
assert(not O.report(match,"please don't attack farm","Kira"))
assert(not O.report(match,"incoming elsewhere","Kira"))
event("CHAT_MSG_INSTANCE_CHAT",secret,secret)
P.render()
assert(alertShown("3 Incoming") and alertShown("Clear") and not alertShown("0s") and alertShown("5+ Incoming") and shown("00:28"))
advance(2)
event("CHAT_MSG_INSTANCE_CHAT","ST - 4 incoming","Other")
advance(.21)
assert(alertShown("4 Incoming") and not alertShown("7 Incoming"))
assert(alertShown("5s") and alertShown("3s") and buttons["4 Incoming"].y>buttons["5+ Incoming"].y)
advance(3); P.render()
assert(announcementCount()==1 and alertShown("2s") and not alertShown("3 Incoming"))
advance(2); P.render()
assert(not alertShown("4 Incoming") and alertShown("Battle Alerts") and announcementCount()==0)
P.cfg.alertDuration=nil
locked=true
-- Lockdown hides dynamic report buttons, but readable calls can still alert.
do
    local oldPlay,oldPlayer,oldGame=PlaySoundFile,P.cfg.playerPing,P.cfg.gamePing
    local pings=0
    P.cfg.playerPing,P.cfg.gamePing=true,true
    PlaySoundFile=function(_,channel)
        assert(channel=="SFX")
        pings=pings+1
        return true
    end
    event("CHAT_MSG_INSTANCE_CHAT","ST - 4 incoming","Scout")
    advance(.21)
    assert(alertShown("4 Incoming") and pings==1)
    event("CHAT_MSG_INSTANCE_CHAT",secret,secret)
    event("CHAT_MSG_INSTANCE_CHAT","ST - 4 incoming","Scout")
    advance(.21)
    assert(announcementCount()==1 and pings==1)
    event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Horde is near victory!")
    advance(.21)
    assert(announcementCount()==2 and pings==2)
    PlaySoundFile,P.cfg.playerPing,P.cfg.gamePing=oldPlay,oldPlayer,oldGame
    advance(11)
end
match.nodes[1].state="Horde"
P.render()
assert(buttons["R"] and not launchers[1].enemy and modeAsset(1)=="Battle")
advance(6)
assert(#messages==0 and #choices==70)
toggleUI()
assert(P.hud:IsShown() and launchers[1].visible)
locked=false
P.render()
assert(not P.hud:IsShown() and not launchers[1].visible)
toggleUI()
assert(P.hud:IsShown())
assert(launchers[1].enemy)
match.team=0
P.render()
assert(not launchers[1].enemy and launchers[2].enemy and modeAsset(1)=="Gear")
P.view=1; P.render()
assert(not launchers[1].visible)
for _,pair in ipairs({{"av","TP"},{"wsg","A flag"},{"di","Mid flag"}}) do
    simulateMatch(pair[1])
    local other=P.d.live
    local actionable=0
    for _,node in ipairs(other.nodes) do
        if node.state~="Destroyed" then actionable=actionable+1 end
    end
    for i,launcher in ipairs(launchers) do
        assert(launcher:IsShown()==(i<=actionable))
        if launcher.visible then
            local row=launcher.defense.row
            local full=pair[1]~="av" or i==actionable
            assert(row.width+launcher.width==(full and 344 or 162),pair[1].." row "..i)
            assert(row.height==26 and row.strata=="LOW")
        end
    end
    for i=7,#choices,7 do
        local cancel=choices[i]
        assert(cancel.x==0 and cancel.y==0 and cancel.caption.text=="Cancel")
        assert(not cancel:GetAttribute("type1") and not cancel:GetAttribute("macrotext1"))
        choices[i-1].scripts.OnEnter()
        assert(cancel.caption.text=="Cancel")
        choices[i-1].scripts.OnLeave()
    end
    local target=({av="IBT",wsg="A flag",di="Ship"})[pair[1]]
    if pair[1]=="di" then
        assert(choices[13].macrotext1=="/i Attack Ship")
        assert(choices[15].macrotext1=="/i Tower - 1 incoming")
        assert(O.report(other,"Attack Tower","Scout"))
        assert(O.report(other,"Attack SC","Scout"))
        assert(O.report(other,"AT clear","Scout"))
    end
    local enemyIndex=({av=7,wsg=1,di=1})[pair[1]]
    if pair[1]=="wsg" then other.nodes[2].state="Home"; other.nodes[2].ends=nil; P.render() end
    assert(launchers[enemyIndex].enemy and modeAsset(enemyIndex)=="Battle")
    if pair[1]=="wsg" then
        local team=other.team
        for faction=0,1 do
            other.team=faction
            P.render()
            assert(launchers[2-faction].enemy and not launchers[1+faction].enemy)
            for i,flag in ipairs({"Alliance flag","Horde flag"}) do
                local home,carrier="79bdff","ff879c"
                if i==2 then home,carrier=carrier,home end
                for _,action in ipairs({"returned","picked up","dropped","captured","returned"}) do
                    send(other,i==1 and "HORDE" or "ALLIANCE","The "..flag.." was "..action.."!")
                    P.render()
                    local row,icon,bar
                    local asset="Interface\\WorldStateFrame\\"..(i==1 and "AllianceFlag" or "HordeFlag")
                    for _,label in ipairs(P.hud.ui.pools.text) do
                        if label.visible and label.x==42 and label.text==flag then row=label end
                    end
                    assert(row and row.rgb==home,flag.." "..action)
                    local sweeps=P.hud.ui.pools.sweeps
                    assert(sweeps.used==(action=="picked up" and 1 or 0))
                    if action=="picked up" then
                        assert(sweeps[1]:IsShown() and sweeps[1].y==row.y-22 and sweeps[1].height==2)
                    else assert(not sweeps[1]:IsShown()) end
                    icon=P.centeredHudIcon(12,row.y,row.x-12,26)
                    assert(icon.texturePath==asset)
                    for _,t in ipairs(P.hud.ui.pools.tex) do
                        if t.visible and t.x==42 and t.y==row.y-22 and t.drawOrder==-1 then bar=t end
                    end
                    assert(icon and icon.tint=="ffffff" and icon.alpha==1)
                    if action=="returned" then assert(bar and bar.tint=="ffffff" and bar.alpha==.5)
                    elseif action=="picked up" then assert(bar and bar.tint==carrier and bar.alpha==1) end
                    assert(launchers[i].enemy==(i==2-faction))
                end
            end
            send(other,"HORDE","The Alliance flag was picked up!")
            send(other,"ALLIANCE","The Horde flag was picked up!")
            P.render()
            local sweeps=P.hud.ui.pools.sweeps
            assert(sweeps.used==2 and sweeps[1].y~=sweeps[2].y)
            local glow=sweeps[1]
            local start=glow.x
            glow.scripts.OnUpdate(glow,.5)
            local moved=glow.x
            assert(moved>start and moved+glow.width<=324 and glow.alpha>0)
            P.render()
            assert(sweeps[1]==glow and glow.x==moved)
            glow.scripts.OnUpdate(glow,1.5)
            assert(glow.x==start)
            send(other,"NEUTRAL","The flags are now placed at their bases.")
            P.render()
            assert(not glow:IsShown() and not sweeps[2]:IsShown())
            local macros={}
            for _,button in ipairs(choices) do
                if button.macrotext1 then macros[button.macrotext1]=true end
            end
            for _,message in ipairs({"EFC out our Tun","EFC up their Ramp","FC out their GY","FC up our Tun","FC at our Roof","EFC at their FR","FC mid"}) do
                assert(macros["/i "..message],message)
                assert(O.report(other,message,"Scout"))
            end
            assert(O.report(other,"EFC from their tunnel","Scout"))
            assert(O.report(other,"FC to our flag room","Scout"))
            P.render()
            assert(announcementCount()==5 and not alertShown("EFC out our Tun") and alertShown("FC Mid"))
            local panel=P.announcementPanel
            local height=panel.h
            P.cfg.alertRows=1
            P.render()
            assert(announcementCount()==1 and alertShown("FC to our FR") and not alertShown("FC Mid"))
            assert(panel.h==height-4*P.UI.hud.step and panel.ui.pools.text[2].text=="1")
            P.cfg.alertRows=9
            P.render()
            assert(announcementCount()==9 and alertShown("EFC out our Tun"))
            assert(panel.h==height+4*P.UI.hud.step and panel.ui.pools.text[2].text=="9")
            P.cfg.alertRows=nil
            P.render()
            assert(alertShown("EFC from their Tun") and alertShown("FC to our FR"))
            advance(10)
            assert(O.report(other,"BG Defender: EFC our GY side.","Scout"))
            assert(O.report(other,"BG Defender: FC mid.","Scout"))
            P.render()
            assert(alertShown("EFC our GY") and alertShown("FC Mid"))
            assert(O.report(other,faction==1 and "A flag safe" or "H flag safe","Scout"))
            P.render()
            assert(alertShown("EFC our GY") and alertShown("FC Mid") and alertShown("Clear"))
            assert(O.report(other,faction==1 and "H flag safe" or "A flag safe","Scout"))
        end
        other.team=team
    end
    event("CHAT_MSG_INSTANCE_CHAT","BG Defender: "..target.." 2 incoming.","Other")
    advance(.21)
    assert(alertShown("2 Incoming"))
    event("CHAT_MSG_INSTANCE_CHAT_LEADER",target.." clear","Other")
    advance(.21)
    assert(alertShown("Clear") and not alertShown("2 Incoming"))
    assert(O.report(other,"Attack "..target.." - 3 defenders","Other"))
    P.render()
    assert(alertShown("ATK 3"))
    advance(10)
    P.render()
    assert(not alertShown("ATK 3"))
    local found=false
    for _,button in ipairs(choices) do
        local expected=pair[1]=="wsg" and "EFC out our Tun" or pair[2].." - 1 incoming"
        if button.macrotext1=="/i "..expected then found=true end
    end
    assert(found)
end
P.d.live=nil
P.render()
for _,button in ipairs(launchers) do assert(not button.visible) end
assert(#messages==0)
do
    local function share(tip)
        for _,h in ipairs(reports) do
            if h.visible and type(h.tip)=="string" and (h.tip==tip or tip~="Click to announce timer in instance chat" and h.tip:find(tip,1,true)==1) then
                reportClick(h,"RightButton")
                assert(#messages==0)
                reportClick(h,"LeftButton")
                assert(#messages==1)
                local expected,description=table.remove(messages),h.tip
                locked=true
                C_ChatInfo.InChatMessagingLockdown=const(false)
                P.render()
                local combat
                for _,hit in ipairs(P.hud.ui.pools.reportHits or {}) do
                    if hit.visible and hit.tip==description then combat=hit; break end
                end
                assert(combat,"Missing combat report "..description)
                combat.scripts.OnClick(combat,"RightButton")
                assert(#messages==0)
                combat.scripts.OnClick(combat,"LeftButton")
                assert(#messages==1 and table.remove(messages)==expected,description)
                locked=false
                C_ChatInfo.InChatMessagingLockdown=nil
                P.render()
                return expected
            end
        end
        error("Missing "..tip)
    end
    local function estimateIcon(asset)
        for _,tex in ipairs(P.hud.ui.pools.tex) do
            if tex.visible and tex.x>330 and tex.y<buttons.Estimate.y and tex.y>buttons.Estimate.y-23
                and tex.texturePath:find(asset..".tga",1,true) then return true end
        end
    end
    local function confirmEstimate(message)
        assert(estimateIcon("Chat"))
        O.echo(P.d.live,message,"Other")
        P.render()
        assert(estimateIcon("Chat"))
        event("CHAT_MSG_INSTANCE_CHAT",message,"Player",nil,nil,nil,nil,nil,nil,nil,nil,123,"ID")
        advance(.25)
        assert(estimateIcon("Check"))
        advance(2)
        P.render()
        assert(estimateIcon("Chat"))
    end
    local estimateTip="Click to announce estimate in instance chat"
    simulateMatch("ab")
    local message=share(estimateTip)
    assert(message=="Estimated 07:36 left (Win).")
    confirmEstimate(message)
    assert(not alertShown("You") and alertShown("Estimate • Win 07:36") and announcementCount()==1)
    assert(share("Announce|nMinimum")==message)
    confirmEstimate(message)
    P.view=4
    P.render()
    assert(share(estimateTip)==message and not O.callsActive())
    P.view=2
    simulateMatch("di")
    message=share(estimateTip)
    assert(message=="Estimated 07:30 left (Win).")
    assert(shown("Aim for about 2 bases to win at this score"))
    confirmEstimate(message)
    assert(share("Announce|nApproximate")==message)
    confirmEstimate(message)
    assert(share("Click to announce timer in instance chat"):find("Ruins contested"))
    for _,code in ipairs({"ab","di"}) do
        simulateMatch(code)
        local game,manager=P.d.live,C_UIWidgetManager
        local firstY=buttons[game.nodes[1].name].y
        game.bars=nil
        local base=game.nodes[1].name
        game.nodes[1].state="Unknown"
        local pair={shownState=1,leftText="995",rightText="|cffffffff1,124 / 2,000|r",
            leftTooltip="Horde",rightTooltip="Alliance"}
        C_UIWidgetManager={GetTopCenterWidgetSetID=const(1),
            GetAllWidgetsBySetID=const({{widgetID=9},{widgetID=10}}),
            GetDoubleIconAndTextWidgetVisualizationInfo=function(id) if id==9 then return pair end end,
            GetDoubleStateIconRowVisualizationInfo=function(id)
                if id==10 then return {shownState=1,leftIcons={{iconState=1,state1Tooltip=base}}} end
            end}
        local function refresh()
            event("UPDATE_UI_WIDGET",{widgetID=9})
            advance(.21)
        end
        locked=true
        refresh()
        assert(game.bars=="1124 / 995" and shown("1124") and shown("995"))
        assert(game.nodes[1].state=="Alliance")
        pair.shownState=0
        refresh()
        assert(buttons[base].y==firstY,code.." objectives moved in combat")
        locked=false
        P.render()
        assert(game.bars=="1124 / 995" and not O.forecast(game,1124,995))
        if code=="di" then assert(shown("Waiting for score update")) end
        assert(not estimateIcon("Chat") and not estimateIcon("Check"))
        assert(buttons[base].y==firstY+19,code.." stalled forecast should use one row")
        P.view=1
        P.render()
        for _,l in ipairs(P.hud.ui.pools.text) do
            assert(not (l.visible and tostring(l.text):match("^Est%. .+ left$")))
        end
        P.view=2
        pair.shownState,pair.leftText,pair.rightText=1,"1000","900"
        refresh()
        assert(game.bars=="1124 / 995")
        pair.leftText,pair.rightText="1000","1250"
        locked=true
        refresh()
        assert(buttons[base].y==firstY+19,code.." objectives moved on recovery in combat")
        locked=false
        P.render()
        assert(game.bars=="1250 / 1000" and shown("1250") and shown("1000"))
        C_UIWidgetManager=manager
    end
    do
        local game=P.d.live
        for team=0,1 do
            game.team=team
            local function checkFlag(side,action,rgb)
                send(game,side,"The flag was "..action.."!")
                P.render()
                for _,label in ipairs(P.hud.ui.pools.text) do
                    if label.visible and label.x==42 and label.text=="Center flag" then
                        assert(label.rgb==rgb)
                        local ours=side==(team==1 and "ALLIANCE" or "HORDE")
                        local asset=action=="picked up" and ours and "CapturedFlag.tga" or "Season.tga"
                        local icon=P.centeredHudIcon(12,label.y,label.x-12,26)
                        assert(icon.texturePath:find(asset,1,true),asset)
                        local sweeps=P.hud.ui.pools.sweeps
                        assert(sweeps.used==(action=="picked up" and 1 or 0))
                        assert(sweeps[1]:IsShown()==(action=="picked up"))
                        if action=="returned" or action=="picked up" then
                            local bar
                            for _,t in ipairs(P.hud.ui.pools.tex) do
                                if t.visible and t.x==42 and t.y==label.y-22 and t.drawOrder==-1 then bar=t end
                            end
                            assert(bar and bar.tint==rgb and bar.alpha==(action=="returned" and .5 or 1),action)
                        end
                        return
                    end
                end
                error("Missing center flag row")
            end
            checkFlag("HORDE","picked up","ff879c")
            checkFlag("NEUTRAL","dropped","ffffff")
            checkFlag("ALLIANCE","picked up","79bdff")
            checkFlag("ALLIANCE","captured","ffffff")
            assert(shown("Respawn 20–25s"))
            assert(share("Click to announce estimated flag respawn in instance chat"):find("Respawn 20–25s",1,true))
            checkFlag("NEUTRAL","returned","ffffff")
        end
    end
    simulateMatch("wsg")
    local manager=C_UIWidgetManager
    local game=P.d.live
    game.bars=nil
    local pair={shownState=1,leftText="1",rightText="|cffffffff2 / 3|r",leftTooltip="Horde",rightTooltip="Alliance"}
    C_UIWidgetManager={GetTopCenterWidgetSetID=const(1),GetAllWidgetsBySetID=const({{widgetID=9}}),
        GetDoubleIconAndTextWidgetVisualizationInfo=function(id) if id==9 then return pair end end}
    event("UPDATE_UI_WIDGET",{widgetID=9})
    advance(.21)
    assert(game.bars=="2 / 1" and shown("2/3") and shown("1/3"))
    local flags={}
    for _,t in ipairs(P.hud.ui.pools.tex) do
        if t.visible and t.y==buttons["2/3"].y-34 and t.texturePath:find("Flag$") then
            assert(t.tint=="ffffff" and (t.alpha==1 or t.alpha==.22))
            flags[#flags+1]=t.alpha==1 and t.texturePath:match("(%a+)Flag$") or "empty"
        end
    end
    assert(table.concat(flags,",")=="Alliance,Alliance,empty,Horde,empty,empty",table.concat(flags,","))
    pair.shownState=0
    O.update(game)
    assert(game.bars=="2 / 1")
    C_UIWidgetManager=manager
    assert(share("Announce|nFlag score"):find("1 capture to win"))
    assert(share("Click to announce timer in instance chat"):find("Horde flag dropped"))
    send(game,"ALLIANCE","Scout captured the Horde flag!")
    P.render()
    assert(shown("Respawn 10–14s") and not game.nodes[1].ends and game.nodes[2].ends==time()+14)
    assert(share("Click to announce estimated flag respawn in instance chat")=="Horde flag - Respawn 10–14s (estimated)")
    local saved=now
    now=now+11
    send(game,"ALLIANCE","Scout captured the Horde flag!")
    P.render()
    assert(shown("Respawn 0–3s"))
    send(game,"NEUTRAL","The flags are now placed at their bases.")
    assert(not game.nodes[1].ends and not game.nodes[2].ends)
    now=saved
    simulateMatch("av")
    assert(shown("Icewing") and not shown("Click an objective timer to announce it in chat"))
    assert(share("Announce|nAlliance"):find("Fortifications remaining"))
    assert(share("Click to announce timer in instance chat"):find("contested"))
    advance(.21)
    assert(not alertShown("You") and announcementCount()==2)
    local names={"DB North","DB South","Icewing","Stonehearth","Iceblood","Tower Point","East Frostwolf","West Frostwolf",
        "Aid Station","Stormpike","Stonehearth","Snowfall Graveyard","Iceblood","Frostwolf","Relief Hut"}
    for _,node in ipairs(P.d.live.nodes) do
        node.state,node.ends,node.span="Contested",time()+60,120
    end
    P.render()
    for _,name in ipairs(names) do assert(shown(name),name) end
end
-- Some clients report a protected call by event without raising a Lua error.
do
    local send,blocked=C_ChatInfo.SendChatMessage,P.actions.blocked
    local attempts,events=0,0
    P.actions.blocked=function() events=events+1 end
    for _,denial in ipairs({"ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN","false"}) do
        simulateMatch("ab")
        C_ChatInfo.InChatMessagingLockdown=const(false)
        locked=true
        P.render()
        local hit=assert(P.hud.ui.pools.reportHits[1])
        assert(hit.visible and rawget(hit,"action"))
        event("ADDON_ACTION_BLOCKED","Other","C_ChatInfo.SendChatMessage()")
        C_ChatInfo.SendChatMessage=function()
            attempts=attempts+1
            if denial=="false" then return false end
            event(denial,addon,"C_ChatInfo.SendChatMessage()")
        end
        local before=attempts
        hit.scripts.OnClick(hit,"LeftButton")
        hit.scripts.OnClick(hit,"LeftButton")
        assert(attempts==before+1)
        P.render()
        for _,button in ipairs(P.hud.ui.pools.reportHits) do
            assert(not button.visible or not rawget(button,"action"))
        end
        locked=false
        P.render()
        assert(#messages==0 and announcementCount()==0)
    end
    assert(events==2)
    C_ChatInfo.SendChatMessage,C_ChatInfo.InChatMessagingLockdown=send,nil
    P.actions.blocked=blocked
end
-- Buttons are anchored separately on UIParent. The HUD must not move away
-- from them when a preference, reputation snapshot or flag score changes.
do
    local L,cfg=P.layout,P.cfg
    local oldRep,oldViews,oldDefault=P.reputationInfo,cfg.mapViews,cfg.bgView
    local oldShow,oldMaps=cfg.showReputation,cfg.reputationMaps
    local oldTop,oldPoint=P.hud.GetTop,launchers[1].SetPoint
    local anchor
    P.hud.GetTop=function(self) return 500+self.h/2 end
    launchers[1].SetPoint=function(self,point,parent,relative,x,y)
        anchor=y
        return oldPoint(self,point,parent,relative,x,y)
    end
    local function combat(on)
        locked=on
        event(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    end
    local tier=6
    P.reputationInfo=function() if tier then return "Test",tier,9000,21000,12000 end end
    cfg.showReputation,cfg.reputationMaps,cfg.mapViews=false,{},nil
    cmd("settings")
    P.model.settings(1)
    for _,code in ipairs({"ab","di","av","wsg"}) do
        simulateMatch(code)
        local m=P.d.live
        L.rememberView(m.map,2)
        assert(O.callsActive(m) and not L.pendingView(m))
        local height=P.hud.h
        combat(true)
        switch("LeftButton")
        assert(P.view==2 and O.callsActive(m) and P.hud.h==height and L.pendingView(m)==1)
        P.setting(m.map)
        assert(P.view==2 and L.pendingView(m)==4 and L.viewFor(m.map)==4)
        switch("LeftButton")
        assert(P.view==2 and not L.pendingView(m))
        P.setting(m.map)
        assert(P.view==2 and L.pendingView(m)==1)
        combat(false)
        assert(P.view==1 and not O.callsActive() and not L.pendingView(m))
        switch("LeftButton")
        switch("LeftButton")
        assert(P.view==2 and O.callsActive(m))
        combat(true)
        switch("LeftButton")
        combat(false)
        assert(P.view==1 and not O.callsActive())
    end
    simulateMatch("ab")
    local initial=buttons.Stables.y
    local function aligned(y)
        assert(buttons.Stables.y==y and anchor==P.hud:GetTop()+y,"Stables moved away from its button")
    end
    aligned(initial)
    combat(true)
    P.setting("Reputation bar")
    aligned(initial)
    combat(false)
    aligned(initial-21)
    combat(true)
    P.setting("Arathi Basin rep")
    aligned(initial-21)
    combat(false)
    aligned(initial)
    tier=nil
    P.setting("Arathi Basin rep")
    combat(true)
    tier=6
    P.render()
    aligned(initial)
    combat(false)
    aligned(initial-21)
    combat(true)
    tier=8
    P.render()
    aligned(initial-21)
    combat(false)
    aligned(initial)
    simulateMatch("wsg")
    local height=P.hud.h
    combat(true)
    P.d.live.bars="1 / 1"
    P.render()
    assert(P.hud.h==height)
    combat(false)
    assert(P.hud.h==height-24)
    combat(true)
    P.d.live.bars="2 / 1"
    P.render()
    assert(P.hud.h==height-24)
    switch("LeftButton")
    local previous=P.d.live
    P.d.live=nil
    P.render()
    assert(not L.pendingView(previous))
    combat(false)
    P.hud.GetTop,launchers[1].SetPoint=oldTop,oldPoint
    P.reputationInfo,cfg.mapViews,cfg.bgView=oldRep,oldViews,oldDefault
    cfg.showReputation,cfg.reputationMaps=oldShow,oldMaps
    cmd("live")
end
do
    local cfg=P.cfg
    local old,game,feed,mute=PlaySoundFile,cfg.gamePing,cfg.showAnnouncements,cfg.announcementsMuted
    local count=0
    PlaySoundFile=function() count=count+1; return true end
    cfg.showAnnouncements,cfg.gamePing,cfg.announcementsMuted=false,true,false
    simulateMatch("ab")
    local function report(text) O.message(P.d.live,"CHAT_MSG_BG_SYSTEM_NEUTRAL",text) end
    report("Near victory!")
    report("Near victory!")
    assert(count==1)
    cfg.showAnnouncements=true
    P.render()
    assert(announcementCount()==0)
    report("Near victory!")
    assert(count==1)
    report("Another event")
    assert(count==2)
    advance(3)
    report("Near victory!")
    assert(count==3)
    cfg.showAnnouncements,cfg.announcementsMuted=false,true
    report("Muted event")
    report("Muted event")
    assert(count==3)
    PlaySoundFile,cfg.gamePing,cfg.showAnnouncements,cfg.announcementsMuted=old,game,feed,mute
end
-- Replay an event storm using the deferred timer mock.
simulateMatch("ab")
local renders,scans,rosters=0,0,0
local render=P.render
P.render=function() renders=renders+1; render() end
C_AreaPoiInfo.GetAreaPOIForMap=function() scans=scans+1; return {} end
GetNumBattlefieldScores=function() rosters=rosters+1; return 0 end
local before=#scheduled
for i=1,1000 do
    event("UPDATE_UI_WIDGET",{widgetID=2})
    event("AREA_POIS_UPDATED")
    event("UPDATE_BATTLEFIELD_SCORE")
end
assert(#scheduled==before+1 and renders==0)
advance(.21)
assert(renders==1 and scans==1 and rosters==1)
event("UPDATE_BATTLEFIELD_SCORE")
P.d.live=nil
advance(.21)
assert(renders==1 and rosters==1)
-- Restricted collections can occur at the list, row or nested icon level.
local blocked=setmetatable({{}},{__index=function() error("restricted field") end})
canaccesstable=function(x) return x~=blocked end
assert(P.read(const(blocked))==nil)
manager.GetAllWidgetsBySetID=const(blocked)
assert(not O.scores(ab,{}))
manager.GetDoubleStateIconRowVisualizationInfo=const({shownState=1,leftIcons=blocked,rightIcons={blocked}})
assert(not O.widget(ab,2))
assert(renders==1 and #messages==0)
assert(P.metrics.restricted>=3 and P.metrics.widgets>=1000 and P.metrics.renders>0)
P.copy:Hide()
cmd("debug")
assert(not P.copy:IsShown())
table.insert(P.unavailable,"TEST_EVENT")
for _,label in ipairs(P.window.ui.pools.text) do
    assert(not label.visible or (label.text~="Callout practice" and label.text~="TEST_EVENT"))
end
assert(P.model.group==8 and not P.layout.draft)
cmd("edit")
for _,label in ipairs(P.layout.window.ui.pools.text) do
    assert(not label.visible or label.text~="Diagnostics")
end
cmd("edit")
cmd("debug")
P.setting("Diagnostics")
assert(P.copy:IsShown() and P.copy.edit.text:find("TEST_EVENT"))
table.remove(P.unavailable)
assert(P.copy.edit.text:find("chatFailures") and not P.copy.edit.text:find("Player"))
P.copy:Hide()
P.setting("Blocked actions")
assert(P.copy:IsShown() and P.copy.edit.text:find("ADDON_ACTION_FORBIDDEN  TestAction  x2",1,true))
P.copy:Hide()
cmd("export")
assert(P.copy.edit.text:find("timestamp,map"))
bg=false
for i=1,65 do now=now+60; P.tick() end
assert(#P.d.performance==60 and P.d.performance[60].at==now)
-- A full history, four maps and repeated visits to idle pages.
do
    local A=P.analytics
    local maps={"Arathi Basin","Warsong Gulch","Darkspear Islands","Alterac Valley"}
    P.d.matches={}
    for i=1,2000 do
        local r={ended=now-2000+i,map=maps[1+i%4],result=i%2==0 and "Win" or "Loss",
            honorGained=10,duration=60,wait=20,damageDone=i,team=1}
        if i>1900 then r.rows={{name="Example",faction=i%2}} end
        P.d.matches[i]=r
    end
    local last=P.d.matches[2000]
    P.d.matches[1996].rp=0
    last.rp=12
    A.changed(last)
    assert(A.summary(5).byMap[maps[1]].rpHour==360)
    assert(A.summary(5).byMap[maps[2]].rpHour==nil)
    last.rp=18
    A.changed(last)
    assert(A.summary(5).byMap[maps[1]].rpHour==540)
    local full=A.summary(5)
    assert(full.n==2000 and full.w==1000 and full.hour==600 and full.q==2000)
    assert(full.best.damageDone==last and full.byMap[maps[1]].n==500 and #A.maps(full)==4)
    assert(full.matches[1]==last and A.players==nil)
    -- Late rosters refresh the scoreboard without rebuilding match totals.
    local revision=A.detailRevision
    last.rows={{name="Late",faction=1}}
    A.changed(last)
    assert(A.summary(5)==full and full.matches[1].rows[1].name=="Late" and A.detailRevision==revision+1)
    P.view=3
    P.d.live,P.summary,P.queues=nil,nil,{}
    P.openHome()
    for _,page in ipairs({"maps","history","world"}) do
        P.model.go(page)
        P.render()
        local pages,builds=P.metrics.pages,P.metrics.summaries
        for i=1,60 do now=now+1; P.render() end
        assert(P.metrics.pages==pages+15 and P.metrics.summaries==builds)
    end
    P.model.go("maps")
    local pages=P.metrics.pages
    last.honorGained=40
    A.changed(last)
    P.render()
    assert(P.metrics.pages==pages+1 and A.summary(5).h==20030)
    local all=A.summary(5)
    P.startSession()
    assert(A.summary(1).n==0 and A.summary(5)==all)
    local nextMatch={ended=now,map=maps[1],result="Win"}
    table.remove(P.d.matches,1)
    table.insert(P.d.matches,nextMatch)
    A.changed(nextMatch)
    assert(A.summary(1).n==1 and A.summary(5).n==2000)
    local today=A.summary(2)
    assert(today.n>=1 and today.expires>now)
    now=today.expires
    assert(A.summary(2).n==0)
    for period,span in ipairs({604800,2592000}) do
        now=nextMatch.ended+span
        assert(A.summary(period+2).n==1)
        now=now+1
        assert(A.summary(period+2).n==0)
    end
end
C_Reputation=nil
assert(loadfile("test-world.lua"))(P)
print("passed")
