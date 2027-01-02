local _,P=...
local O,UI,U=P.objectives,P.UI,P.studio.ui
local width,step=468,56
local postWidth,postHeight=204,34
local frame,preview,match,choice,skip

local function liveReport(refresh)
    if not preview and match and match==P.d.live and not P.uiHidden and not P.layout.draft then
        return P.buffReport(match,refresh)
    end
end

local function close()
    if InCombatLockdown() then return end
    if match then match.buffChecked=true end
    preview=nil
    O.updateBuffReminder()
end

local function clearCast(b)
    b:SetAttribute("type1",nil)
    b:SetAttribute("unit",nil)
    b:SetAttribute("spell",nil)
    b.row=nil
    b:Hide()
end

-- Don't redirect a click to a different player if the roster or auras
-- changed under the cursor. A fresh draw will offer the next recipient.
local function beforeCast(b,button)
    if button~="LeftButton" or InCombatLockdown() then return end
    local _,_,missing=liveReport(true)
    local old=b.row
    if old and missing then
        for _,row in ipairs(P.buffRows(missing,choice)) do
            if row.unit and row.unit==old.unit and row.guid==old.guid
                and row.target==old.target and row.name==old.name then
                P.actions.note("Missing buff cast")
                return
            end
        end
    end
    b:SetAttribute("type1",nil)
end

-- Keep the title in place as the buff list grows or shrinks. Until the
-- first drag, retain the original position above the action bars.
local function place(f)
    f:ClearAllPoints()
    if type(P.cfg.buffX)=="number" and type(P.cfg.buffY)=="number" then
        f:SetPoint("TOP",UIParent,"CENTER",P.cfg.buffX,P.cfg.buffY)
    else
        f:SetPoint("BOTTOM",UIParent,"CENTER",0,-126)
    end
end

local moving
local function stopDrag(save)
    if not moving then return end
    -- The secure parent can hide mid-drag. Defer protected changes until
    -- combat ends and restore the last completed drag.
    if InCombatLockdown() then moving="interrupted"; return end
    frame:StopMovingOrSizing()
    frame:SetUserPlaced(false)
    if save and moving=="dragging" then
        P.cfg.buffX,P.cfg.buffY=P.layout.coordinates(frame)
    end
    moving=nil
    place(frame)
end

local function create()
    -- The shared secure parent hides both actions immediately in combat.
    local f=CreateFrame("Frame",nil,O.reportLayer())
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:Hide()
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f.ui=UI.canvas(f)
    local title=CreateFrame("Frame",nil,f)
    f.title=title
    title:SetPoint("TOPLEFT")
    title:SetSize(width-46,58)
    title:EnableMouse(true)
    title:RegisterForDrag("LeftButton")
    local hint=title:CreateTexture(nil,"HIGHLIGHT")
    hint:SetTexture(UI.media.."MoveCursor.tga")
    hint:SetSize(16,16)
    hint:SetPoint("CENTER")
    title:SetScript("OnDragStart",function()
        if moving or InCombatLockdown() then return end
        moving="dragging"
        f:StartMoving()
    end)
    title:SetScript("OnDragStop",function() stopDrag(true) end)
    title:SetScript("OnHide",function() stopDrag(false) end)
    local cast=CreateFrame("Button",nil,f,"SecureActionButtonTemplate")
    f.cast=cast
    UI.highlight(cast)
    cast:RegisterForClicks("LeftButtonDown","LeftButtonUp")
    cast:SetScript("PreClick",beforeCast)
    cast:SetScript("PostClick",function(self,button,down)
        if not down and not InCombatLockdown() then O.updateBuffReminder() end
    end)
    local post=O.makeReportButton("Buff report",f)
    f.post=post
    post:SetSize(postWidth,postHeight)
    post:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-16,14)
    post.buildReport=function() return liveReport(true) end
    post:SetScript("PostClick",function(self,button,down)
        if button~="LeftButton" or down or InCombatLockdown() then return end
        if self:GetAttribute("macrotext1") then close() else O.updateBuffReminder() end
    end)
    return f
end

local function cycle()
    if InCombatLockdown() then return end
    choice=choice+1
    O.updateBuffReminder()
end

local function toggleSkip()
    if InCombatLockdown() or preview then return end
    skip=not skip
    O.updateBuffReminder()
end

local function drawRow(c,row,y)
    local color=row.own and "mint" or "sub"
    c:card(16,y,width-32,50,row.own and "active" or "card")
    c:inventoryIcon(24,y+6,38,row.icon,row.own and "mint" or "track")
    U.fit(c,72,y+3,188,24,row.name,15,"sky")
    local count=row.count==1 and "1 player missing" or row.count.." players missing"
    if row.blessings then count=row.count==1 and "1 needs a blessing" or row.count.." need a blessing" end
    if row.group then count="Group buff • "..row.count.." missing" end
    if row.unknown then
        if row.count==0 then count=row.group and "Group buff • manual check" or "Check manually"
        else count=row.count.." missing • "..row.unknown.." unknown" end
    end
    U.fit(c,72,y+27,188,20,count,13,row.unknown and "gold" or row.group and "mint" or "dim")
    if row.cycle then
        U.icon(c,418,y+9,"Right",cycle,"Choose the next blessing")
    end
    if row.own then
        local x=row.cycle and 264 or 296
        c:card(x,y+8,148,34,row.target and "rankFill" or "raised",-3)
        local action=row.target and "Cast on "..row.target or "No eligible target"
        UI.fitHudText(c:label(x+4,y+8,140,34,action,14,color,"CENTER"),14,row.target)
    end
    if row.unit then
        local b=frame.cast
        b.row=row
        b.tip="Cast "..row.name.." on "..row.target
        if row.group then b.tip=b.tip.."|nGroup casts may consume a reagent." end
        b:SetAttribute("spell",row.name)
        b:SetAttribute("unit",row.unit)
        b:SetAttribute("type1","spell")
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT",frame,"TOPLEFT",16,-y)
        b:SetSize(row.cycle and 400 or width-32,50)
        b:Show()
    end
end

local function draw(text,status,missing)
    local rows=P.buffRows(missing,choice,preview)
    local c,post=frame.ui,frame.post
    local unknown,confirmed=false,false
    for _,row in ipairs(rows) do
        if row.unknown then unknown=true end
        if row.count>0 then confirmed=true end
    end
    local top=unknown and 96 or 70
    local height=top+math.max(1,#rows)*step+60
    frame:SetSize(width,height)
    if not frame:IsShown() then place(frame) end
    c:begin()
    c:rect(0,0,width,height,"bg",-8)
    local map=not preview and match.map or "Arathi Basin"
    U.battleHeader(c,{w=width,map=map,scene=O.scene(map)},unknown and "Buff check" or "Missing buffs")
    local clock=preview and "Preview" or "Waiting for gates"
    if not preview and match.startsAt then
        clock=(match.estimatedStart and "Est. " or "Gates in ")..math.ceil(match.startsAt-time()).."s"
    end
    U.fit(c,300,12,116,34,clock,14,preview and "violet" or "gold","RIGHT")
    U.icon(c,width-41,13,"Close",close,preview and "Close preview" or "Dismiss for this battle")
    if unknown then
        local hint=status and "Roster loading. Check these buffs while we retry."
            or confirmed and "Some buffs are hidden. Only confirmed counts are shown."
            or "WoW hides buff details. Post a general reminder to the group."
        U.fit(c,16,62,width-32,26,hint,13,"sub")
    end
    local actionable=false
    for i,row in ipairs(rows) do
        drawRow(c,row,top+(i-1)*step)
        if row.unit then actionable=true end
    end
    if not actionable then clearCast(frame.cast) end
    if #rows==0 then U.mid(c,16,top,width-32,50,status,15,"sub") end

    local y=height-postHeight-14
    U.rule(c,16,y-10,width-32)
    c:card(18,y+8,18,18,skip and "primary" or "track")
    if skip then c:icon("Check",20,y+10,14,"white") end
    c:label(46,y,184,34,"Do not show again",14,preview and "dim" or "sub")
    if not preview then
        c:hit(14,y,214,34,toggleSkip,"Turn off future reminders when this dialog closes. Re-enable in Battle Alerts.")
    end
    local postX=width-postWidth-16
    c:card(postX,y,postWidth,postHeight,text and "primary" or "raised",-2)
    U.mid(c,postX,y,postWidth,postHeight,"Post reminder",15,text and "white" or "dim")
    c:finish()
    post.tip=text and ("Post to instance chat\n"..text) or nil
    O.setReportText(post,text)
    if text then post:Enable() else post:Disable() end
    post:Show()
    frame:Show()
end

function O.updateBuffReminder()
    if not RegisterStateDriver or InCombatLockdown() then return end
    if moving=="interrupted" then stopDrag(false) end
    local current=P.d.live
    local text,status,missing
    if not P.uiHidden and not P.layout.draft then
        text,status,missing=P.buffReport(current)
    end
    if preview and (text or status or P.uiHidden or P.layout.draft
        or not P.window:IsShown() or P.interface.pageName()~="settings") then
        preview=nil
    end
    if match and (match~=current or not (text or status)) then
        if skip then
            P.cfg.buffReminder=false
            if P.window:IsShown() then P.refresh() end
            text,status,missing=nil,nil,nil
        end
        match,skip=nil,nil
    end
    if not preview and not text and not status then
        if frame and frame:IsShown() then
            stopDrag(false)
            clearCast(frame.cast)
            O.setReportText(frame.post,nil)
            frame.post:Hide()
            frame:Hide()
        end
        return
    end
    if not frame then frame=create() end
    if not preview and current~=match then match,choice=current,0 end
    if not moving then draw(text,status,missing) end
end

function P.previewBuffReminder()
    if InCombatLockdown() then
        print("PvP Arsenal • Preview the buff reminder after combat.")
        return
    end
    if not match then
        preview,choice=true,0
        O.updateBuffReminder()
    end
end
