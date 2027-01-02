local _,P=...
local W=P.world
local T=P.UI.tooltip
local function color(e)
    local class=RAID_CLASS_COLORS and RAID_CLASS_COLORS[e.class]
    if class then return string.format("%02x%02x%02x",class.r*255,class.g*255,class.b*255) end
    return P.UI.classColors[P.UI.classIndex[e.class]] or "text"
end
local function classLabel(e)
    local token=e.class
    if not token or token=="" then return "" end
    local name=P.UI.classNames[P.UI.classIndex[token]] or token:sub(1,1):upper()..token:sub(2):lower()
    name=P.L(name)
    local tint=color(e)
    return tint=="text" and name or "|cff"..tint..name.."|r"
end
local function level(e)
    return e.level and e.level>0 and tostring(e.level) or "?"
end
local function identity(e)
    return e.name.."   •   "..level(e).." "..classLabel(e)
end
W.identity,W.color,W.level,W.classLabel=identity,color,level,classLabel
local function details(tip,e)
    T.title(tip,identity(e))
    if e.guild then T.line(tip,e.guild,"dim") end
    if e.spell then T.line(tip,"Killing spell • "..e.spell,"timerGold") end
    if e.reason then T.line(tip,e.reason,"red") end
end
local contextWidth,itemHeight=268,30
local function setupMenu(f)
    f.ui=P.UI.canvas(f,true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:Hide()
    f:SetScript("OnShow",function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
    f:SetScript("OnHide",function(self)
        self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    end)
    f:SetScript("OnEvent",function(self)
        if self:IsMouseOver() then return end
        self:Hide()
    end)
end

local function mark(d,e,reason)
    W.menu:Hide()
    W.mark(d,e,reason)
    P.render()
end

-- Keep the selected player in the menu's callbacks even if nearby rows reorder.
local function menu(e)
    local f,d,menuWidth=W.menu,P.d,contextWidth
    f:Hide()
    local saved=W.list(d)[e.guid]
    local ui=f.ui
    ui:begin()
    local y=4
    local function option(title,fn,tint,selected)
        if selected then
            ui:card(4,y,menuWidth-8,itemHeight,"active",-3)
            ui:icon("Check",menuWidth-28,y+8,14,"accent")
        end
        ui.fitHudText(ui:label(14,y,menuWidth-44,itemHeight,title,14,selected and "violet" or tint or "sub"),14)
        ui:hit(4,y,menuWidth-8,itemHeight,function(button)
            if button~="RightButton" then f:Hide(); fn() end
        end)
        y=y+itemHeight
    end
    ui.fitHudText(ui:label(14,y,menuWidth-48,24,e.name,16,color(e),nil,nil,true),16)
    ui:icon("Close",menuWidth-27,y+5,14,"sub")
    ui:hit(menuWidth-34,y,30,26,function() f:Hide() end,"Close")
    ui:label(14,y+24,menuWidth-28,22,saved and "Change Kill on Sight reason" or "Add to Kill on Sight",13,"sky")
    y=y+50
    for _,reason in ipairs(W.reasons) do
        option(reason,function() mark(d,e,reason) end,nil,saved and saved.reason==reason)
    end
    ui:art("Strip",12,y+3,menuWidth-24,1,"track")
    y=y+7
    option("View encounters",function() W.navigate(1,e.guid) end,"blue")
    if saved then option("Remove from KoS",function() mark(d,e,nil) end,"red") end
    ui:card(0,0,menuWidth,y+4,"track",-6)
    ui:card(1,1,menuWidth-2,y+2,"nav",-5)
    f:SetSize(menuWidth,y+4)
    f:ClearAllPoints()
    local x,cy=P.read(GetCursorPosition)
    local scale=P.read(UIParent.GetEffectiveScale,UIParent) or 1
    if x and cy then f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale+3,cy/scale)
    else f:SetPoint("TOPLEFT",W.panel,"TOPRIGHT",4,0) end
    ui:finish()
    f:Show()
end
local function toggle(key,default)
    if P.cfg[key]==nil then return default end
    return P.cfg[key]
end
function W.settings(tab)
    local rows={}
    local section,group="Tracking"
    local function option(title,desc,value,action,sample,disabled)
        if tab and section~=tab then return end
        rows[#rows+1]={"Battle",title,desc,value,action,sample,group=group,disabled=disabled}
    end
    local function switch(key,title,desc,sample)
        local on=toggle(key,not sample and key~="infer")
        local reason
        if P.cfg.nearby==false and (section=="Enemy alerts" or key=="worldClick") then
            reason="Turn on Threat Tracker to use this setting."
        elseif P.cfg.stealth==false and (key=="infer" or key=="prominent" or key=="sound_stealth") then
            reason="Turn on Stealth warnings to use this option."
        elseif P.cfg.onlyKos and key=="sound_enemy" then
            reason="Turn off Kill on Sight only to hear nearby enemy sounds."
        end
        local value=on and "On" or "Off"
        if reason then
            option(title,desc,value,nil,nil,reason)
        else
            option(title,desc,value,function() P.cfg[key]=not on end,sample)
        end
    end
    switch("worldLog","Track encounters","Keep the last 500 fights per character, even with the tracker hidden.")
    group="Targeting and detection"
    switch("worldClick","Click to target","Left-click a row to target. Assignments lock in combat.")
    if W.nameplatesOff() then
        local locked=P.read(InCombatLockdown)
        option("Enemy nameplates off","Enable WoW's enemy nameplates for better detection.",
            locked and "After combat" or "Enable",not locked and function()
                if not P.read(InCombatLockdown) then
                    P.read(C_CVar and C_CVar.SetCVar or SetCVar,"nameplateShowEnemies","1")
                end
            end or nil)
    end
    section,group="Enemy alerts",nil
    switch("stealth","Stealth warnings","Show detected stealth abilities for 15 seconds.")
    group="Stealth detection"
    switch("infer","Possible stealth","Flag rogues or druids who disappear nearby.")
    switch("prominent","Prominent warning","Show an extra warning for three seconds.")
    switch("sound_stealth","Stealth sound","Override other sounds when stealth is detected.","stealth")
    group="Other enemy sounds"
    switch("sound_enemy","Nearby enemy sound","Play at most once every 15 seconds.","enemy")
    switch("sound_kos","Kill on Sight sound","Play at most once per player per minute.","kos")
    return rows
end

local abilities={Stealth=1784,Vanish=1856,Prowl=5215,Shadowmeld=20580,
    ["Possible stealth"]=1784,["Possible prowl"]=5215}
local pingLabels={Attack="Attack",Warning="Warning",Assist="Assist",OnMyWay="On my way",
    NonThreat="Information",Threat="Threat",Unknown="Group ping"}
local function pingKit(e)
    local pin=e.ping
    if pin and pin.expires>time() then return pin.kit end
end
local function tooltip(tip,e,clickable)
    details(tip,e)
    local kit=pingKit(e)
    if kit then T.line(tip,"Ping • "..(pingLabels[kit] or kit),"gold") end
    local count,last=0,nil
    for _,r in ipairs(P.d.encounters or {}) do
        if r.guid==e.guid then count=count+1; last=r end
    end
    T.line(tip,count..(count==1 and " encounter" or " encounters"),"blue")
    if last then T.line(tip,"Last encounter • "..date("%d %b %H:%M",last.at)) end
    if e.warning then T.line(tip,e.warning,"timerGold") end
    if e.targeting and time()==e.at then T.line(tip,"Targeting you","red") end
    T.line(tip," ")
    if clickable then
        local locked=P.read(InCombatLockdown)
        if not locked and e.guid and e.guid==P.read(UnitGUID,"target") then
            T.line(tip,"Left-click to ping this enemy","violet")
        else
            T.line(tip,"Left-click row to target","violet")
        end
        if locked then T.line(tip,"Shift+left-click to ping Attack on your current target","violet") end
    elseif P.cfg.worldClick~=false and P.read(InCombatLockdown) then
        T.line(tip,"New targeting assignments unlock after combat.","dim")
    end
    T.line(tip,"Right-click to manage","violet")
end

-- Keep protected buttons off the movable HUD's parent/anchor chain. The panel
-- follows the first fixed button in lockdown, never the other way around.
-- Keep all three UIParent frames below Blizzard windows. Row hit areas
-- inherit the panel's level + 1, so target buttons must sit one level higher.
local trackerStrata,trackerLevel="LOW",1
local bindings={}
-- Forever /ping types 5 and 1 are informational and Attack. Secure actions
-- cannot be reassigned in combat, so reserve a modifier for the live target.
local infoPing="/ping [@target,nocombat,harm,nodead] 5"
local attackPing="/ping [@target,combat,harm,nodead] 1"
-- A bare /ping uses the receiver under the cursor. As on Blizzard unit
-- frames, pass the unit GUID straight to the native ping manager. Never
-- compare or save a restricted GUID, or put a nameplate token in a macro.
local plateAttack,plateInfo="/ping 1","/ping 5"
local function pingEnemy(self)
    local slot=bindings[self.trackerIndex]
    local e=slot and slot.enemy or self.pingEnemy
    if type(e)=="table" and e.plate and W.temporary[e.plate]==e then return e end
end
local function receiverInfo(self)
    local e=pingEnemy(self)
    if e then return {guid=UnitGUID(e.plate)} end
    return {}
end
local function receiver(frame,e)
    if not e and frame.GetTargetInfo~=receiverInfo then return end
    if frame.GetTargetInfo~=receiverInfo then
        frame.GetIsPingable=function(self) return pingEnemy(self)~=nil end
        frame.GetAllowRadialWheel=function() return true end
        frame.GetTargetInfo=receiverInfo
    end
    local enabled=e and true or nil
    if frame:GetAttribute("ping-receiver")~=enabled then frame:SetAttribute("ping-receiver",enabled) end
    frame.pingEnemy=e
end
local function plateTip(active,clickable)
    if not active then return "Enemy no longer visible" end
    if clickable then
        return P.read(InCombatLockdown) and "Left-click to ping Attack on this enemy" or "Left-click to ping this enemy"
    end
    return "Use your WoW ping key over this row to ping the enemy."
end
local function beforeTargetClick(self,button,down)
    if down then return end
    if button=="RightButton" then P.actions.note("Threat right-click"); return end
    if button~="LeftButton" then return end
    local slot=bindings[self.trackerIndex]
    if not slot then return end
    if P.read(InCombatLockdown) then
        P.actions.note((slot.enemy.plate or P.read(IsShiftKeyDown)) and "Threat attack ping" or "Threat target")
        return
    end
    -- Read the actual target before /targetexact runs, not the last scan.
    if slot.enemy.plate then
        P.actions.note("Threat nameplate ping")
        self:SetAttribute("macrotext1",plateInfo)
    elseif slot.enemy.guid and slot.enemy.guid==P.read(UnitGUID,"target") then
        P.actions.note("Threat target ping")
        self:SetAttribute("macrotext1",infoPing)
    else
        P.actions.note("Threat target")
    end
end
local function afterTargetClick(self,button,down)
    if down or button~="LeftButton" or P.read(InCombatLockdown) then return end
    local slot=bindings[self.trackerIndex]
    if slot and slot.enemy.plate then
        self:SetAttribute("macrotext1",plateAttack)
    elseif slot and self:GetAttribute("macrotext1")==infoPing then
        self:SetAttribute("macrotext1","/targetexact "..slot.name)
    end
end
W.targets={}
local function createTargets()
    if W.targets[1] or P.read(InCombatLockdown) then return end
    for i=1,10 do
        local b=CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate")
        W.targets[i]=b
        b:Hide()
        b:SetFrameStrata(trackerStrata)
        b:SetFrameLevel(trackerLevel+2)
        b:RegisterForClicks("AnyDown","AnyUp")
        b:SetAttribute("useOnKeyDown",false)
        b.trackerIndex=i
        b:SetScript("PreClick",beforeTargetClick)
        b:SetScript("PostClick",afterTargetClick)
        b:HookScript("OnClick",function(_,button,down)
            if button=="RightButton" and not down and bindings[i] and not bindings[i].enemy.plate then menu(bindings[i].enemy) end
        end)
        b:SetScript("OnEnter",function(self)
            if not bindings[i] then return end
            GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
            local e=bindings[i].enemy
            if e.plate then T.text(GameTooltip,plateTip(pingEnemy(self),true),true)
            else tooltip(GameTooltip,e,true) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    end
end
local function clearBinding(i,b)
    b:Hide()
    receiver(b,nil)
    b:SetAttribute("type1",nil)
    b:SetAttribute("macrotext1",nil)
    b:SetAttribute("shift-type1",nil)
    b:SetAttribute("shift-macrotext1",nil)
    bindings[i]=nil
end
function W.clearTargets()
    if P.read(InCombatLockdown) then return end
    for i,b in ipairs(W.targets) do
        if bindings[i] then
            clearBinding(i,b)
        end
    end
end
local function bind(slots)
    createTargets()
    local f=W.panel
    local left,top=f:GetLeft(),f:GetTop()
    if not left or not top then W.clearTargets(); return end
    for i,b in ipairs(W.targets) do
        local slot=slots[i]
        if slot then
            local name=slot.enemy.name
            local plate=slot.enemy.plate
            receiver(b,plate and slot.enemy or nil)
            if not bindings[i] or bindings[i].name~=name or bindings[i].enemy.plate~=plate then
                b:SetAttribute("shift-type1","macro")
                b:SetAttribute("shift-macrotext1",plate and plateAttack or attackPing)
                b:SetAttribute("type1","macro")
                b:SetAttribute("macrotext1",plate and plateAttack or "/targetexact "..name)
            end
            slot.name=name
            bindings[i]=slot
            b:SetScale(f:GetScale())
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left,top-slot.y)
            b:SetSize(slot.width,slot.height)
            b:Show()
        elseif bindings[i] then
            clearBinding(i,b)
        end
    end
end

local style=P.UI.hud
local function enemyHeader(ui,w,count)
    return ui:panelHeader(0,w,P.UI.panelIcons[3],"Threat Tracker",count>0 and count or "")
end

-- Keep target buttons and names in the same position as warnings come and go.
local function row(ui,e,y,w,preview,active,assignedName)
    local now,h=time(),style.row
    local age=math.max(0,now-e.at)
    local selected=preview and e.selected or e.guid and e.guid==W.units.target
    local index=1+math.floor((y-style.header-style.gap)/style.step)
    ui:hudRow(style.rowInset,y,w-2*style.rowInset,index,selected)
    if e.reason and not selected then ui:rowIndicator(0,y,h,"red") end
    if CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[e.class] then
        ui:classIcon(e.class,14,y+(h-style.icon)/2,style.icon)
    else ui:icon("Battle",14,y+(h-style.icon)/2,style.icon,"sub") end
    local targeting=age==0 and e.targeting
    local warning=active and e.warning and now-e.warned<15
    local width=(not active or targeting) and w-198 or w-(warning and 130 or 82)
    local kit=preview and e.samplePing or pingKit(e)
    if kit then width=width-24 end
    local name=ui:label(40,y,width,h,assignedName or e.name,style.body,color(e),nil,nil,true)
    if not e.plate then P.UI.fitHudText(name,style.body) end
    if kit then
        local x=44+math.min(width,math.ceil(name:GetStringWidth()))
        local atlas="Ping_Marker_Icon_"..kit
        if kit~="Unknown" and P.read(C_Texture and C_Texture.GetAtlasInfo,atlas) then
            ui:art("Chat",x,y+3,20,20,"white"):SetAtlas(atlas,false)
        else
            ui:icon(kit=="Attack" and "Battle" or "Chat",x+2,y+5,16,kit=="Attack" and "red" or "gold")
        end
    end
    if age>0 or not active then
        local r,g,b=name:GetTextColor()
        name:SetTextColor(r,g,b,active and math.max(.5,1-age/28) or .5)
    end
    if not active then ui:label(w-157,y,69,h,e.dead and "Dead" or "Last seen",style.detail,"dim","RIGHT")
    elseif targeting then ui:label(w-157,y,69,h,"Targets you",style.detail,"red","RIGHT") end
    local playerLevel=P.read(UnitLevel,"player")
    local danger=playerLevel and playerLevel>0 and e.level and e.level>playerLevel+2
    ui:label(w-36,y,36-style.inset,h,level(e),style.body,danger and "red" or "sub","RIGHT")
    if warning then
        local spell=abilities[e.warning]
        local texture=spell and P.read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,spell)
        local x=w-85
        ui:art("Strip",x,y+4,18,18,"violet")
        local icon=ui:art("Strip",x+1,y+5,16,16,"violet",2)
        icon:SetTexture(texture or "Interface\\Icons\\Ability_Stealth")
        icon:SetTexCoord(.07,.93,.07,.93)
        local prefix=e.possible and "?" or ""
        ui:label(x+19,y,30,h,prefix..(15-now+e.warned).."s",style.detail,"violet","CENTER")
    end
    if e.plate and active then
        -- A restricted name may be passed directly to a font string, never
        -- measured, compared, stored or used to build a macro.
        local ok,value=pcall(UnitName,e.plate)
        if ok and issecretvalue and issecretvalue(value) then
            pcall(name.SetText,name,value)
        end
    end
    if not preview then
        local hit
        if e.plate then
            hit=ui:hit(0,y,w,h,nil,plateTip(active,false))
        else
            hit=ui:hit(0,y,w,h,function(btn) if btn=="RightButton" then menu(e) end end,
                function(tip) tooltip(tip,e,false) end)
        end
        -- These ordinary row buttons also cover contacts added during
        -- lockdown, when secure click buttons cannot be moved or created.
        receiver(hit,e.plate and active and e or nil)
    end
    return h
end

local function sampleRows(now,warned)
    return {{name="Shadowfang",class="ROGUE",level=60,reason="Corpse camping",warning="Vanish",warned=warned,at=now,selected=true},
            {name="Frostbite",class="MAGE",level=58,reason="Ganking",at=now,samplePing="Attack"},
            {name="Bloodrage",class="WARRIOR",level=60,at=now,targeting=true}}
end

-- Use the same rows as the layout editor, without live targeting or ping macros.
function W.drawPractice(ui,selected)
    local now,w=time(),ui.panelWidth
    local rows=sampleRows(now,now)
    rows[1].selected=false
    local y=enemyHeader(ui,w,#rows)
    local enemy
    for _,e in ipairs(rows) do
        if e.targeting then e.selected=selected end
        local h=row(ui,e,y,w,true,true)
        if e.targeting then
            enemy=e
            ui:practice("threat",style.rowInset,y,w-2*style.rowInset,h,"Information ping on "..e.name)
        end
        y=y+h+style.gap
    end
    return y,enemy
end

local function prominentWarning(ui,alert,y,w,now)
    if alert and alert.warning and now-alert.warned<3 and P.cfg.prominent~=false then
        ui:card(style.rowInset,y+3,w-2*style.rowInset,style.row,"raised")
        ui:hudLabel(14,y+3,w-28,style.row,alert.warning.."   •   "..alert.name,style.value,"violet","CENTER")
        return y+style.row+6
    end
    return y
end

-- Static rows only. Never assign targets or change live detection state.
function W.drawSample(ui,cfg)
    local now,w=time(),P.layout.width(3,cfg)
    local rows=sampleRows(now,now)
    if P.cfg.stealth==false then rows[1].warning=nil end
    if cfg.onlyKos then rows[3]=nil end
    if P.cfg.stealth~=false and P.cfg.infer==true then
        rows[#rows+1]={name="Nightleaf",class="DRUID",level=60,warning="Possible prowl",possible=true,warned=now-4,at=now-4}
    end
    if not cfg.onlyKos then
        for _,name in ipairs({"Ironhide","Sunfire","Farsight","Rime","Ashen","Oakheart","Starfall"}) do
            rows[#rows+1]={name=name,class="WARRIOR",level=60,at=now-2}
        end
    end
    local y,limit=enemyHeader(ui,w,#rows),math.min(#rows,cfg.worldRows or 8)
    for i=1,limit do y=y+row(ui,rows[i],y,w,true,true)+style.gap end
    if #rows>limit then
        ui:label(12,y,w-24,style.row,"+"..(#rows-limit).." more enemies",style.body,"sub")
        y=y+style.row
    end
    return prominentWarning(ui,rows[1],y,w,now)+style.gap
end

function W.draw()
    if P.layout.draft or P.layout.moving then return end
    local f=W.panel
    local locked=P.read(InCombatLockdown)
    local pinned=locked and bindings[1]
    if P.uiHidden and not pinned then
        W.clearTargets()
        W.menu:Hide()
        f:Hide()
        return
    end
    if W.pinned~=(not not pinned) then
        -- Clamping the panel after adding rows would move it away from its
        -- fixed click targets. Restore normal clamping when combat ends.
        f:SetClampedToScreen(not pinned)
        W.pinned=not not pinned
    end
    local rows=W.rows()
    local now=time()
    local alert=W.alert
    if not pinned and (P.cfg.nearby==false or not P.layout.visible(3) or (#rows==0 and P.cfg.worldHideEmpty)) then
        W.clearTargets()
        f:Hide()
        if P.d.live then W.menu:Hide() end
        return
    end
    if pinned then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",W.targets[1],"TOPLEFT",0,pinned.y)
    else
        P.layout.place(f,3,P.cfg,P.hud)
    end
    local ui,w=f.ui,P.layout.width(3,P.cfg)
    ui:begin()
    local y=enemyHeader(ui,w,#rows)
    if #rows==0 and not pinned then
        local message=P.cfg.onlyKos and "No matching enemies detected" or "No enemies detected"
        local stats=W.plateStats
        if not P.cfg.onlyKos and stats and (stats.unknownPlayer>0 or stats.unknownTeam>0) then
            message="Some nameplates cannot be identified"
        end
        ui:hudLabel(14,y,w-28,style.row,message,style.body,"sub")
        y=y+style.row
    end
    local slots,used,live={},{},{}
    for _,e in ipairs(rows) do live[e.guid or e]=e end
    if pinned then
        -- A ping-only macro has no fixed target. Reuse an empty receiver
        -- for a new plate without moving or changing any protected button.
        local reserved={}
        for _,slot in ipairs(bindings) do reserved[slot.enemy]=true end
        for _,slot in ipairs(bindings) do
            local current=live[slot.enemy.guid or slot.enemy]
            if not current and slot.enemy.plate then
                for _,candidate in ipairs(rows) do
                    if candidate.plate and not reserved[candidate] then
                        current=candidate
                        reserved[candidate]=true
                        break
                    end
                end
            end
            if current then
                slot.enemy=current
                if current.plate then slot.name=current.name end
            end
            used[slot.enemy]=true
            y=slot.y+row(ui,slot.enemy,slot.y,w,false,current~=nil,slot.name)+style.gap
        end
    end
    local drawn,extra=0,0
    local capacity=math.max(0,(P.cfg.worldRows or 8)-(pinned and #bindings or 0))
    local canBind=not locked and P.cfg.worldClick~=false
    for _,e in ipairs(rows) do
        if not used[e] then
            if drawn<capacity then
                local h=row(ui,e,y,w,false,true)
                if canBind and (e.plate or e.name:match("^[%a\128-\255 '%-]+$")) then
                    slots[#slots+1]={enemy=e,y=y,width=w,height=h}
                end
                y=y+h+style.gap
                drawn=drawn+1
            else extra=extra+1 end
        end
    end
    if extra>0 then ui:label(12,y,w-24,style.row,"+"..extra.." more enemies",style.body,"sub"); y=y+style.row end
    y=prominentWarning(ui,alert,y,w,now)
    if W.nameplatesOff() then
        ui:hudLabel(14,y,w-28,style.row,"Nameplates off • Settings → Tracking",style.body,"gold","CENTER")
        y=y+style.row
    end
    f:SetSize(w,y+style.gap)
    ui:finish()
    f:Show()
    if not locked then
        if #slots>0 then bind(slots) else W.clearTargets() end
    end
end
function W.setup(fixedPanel)
    W.start()
    createTargets()
    local f=fixedPanel("ForeverPvPNearby",P.objectives.hudWidth,40)
    W.panel=f
    f.ui=P.UI.canvas(f,true)
    f:Hide()
    f:SetFrameStrata(trackerStrata)
    f:SetFrameLevel(trackerLevel)
    W.menu=fixedPanel("ForeverPvPEnemyMenu",contextWidth,140)
    setupMenu(W.menu)
    W.menu:SetFrameStrata(trackerStrata)
    W.menu:SetFrameLevel(trackerLevel+3)
    local search=CreateFrame("EditBox",nil,P.window)
    search:SetFontObject(GameFontHighlight)
    search:SetTextColor(P.UI.rgb("text"))
    search:SetTextInsets(6,6,0,0)
    W.search=search
    search:SetAutoFocus(false)
    search:SetText("")
    search:SetSize(180,30)
    search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged",function(_,user) if user then P.interface.searchChanged() end end)
    search:Hide()
end
