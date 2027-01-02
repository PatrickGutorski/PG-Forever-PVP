local _,P=...
local O,UI=P.objectives,P.UI
local size,gap,pad=40,6,8
local height,controlSize=88,26
local frame,preview,match,choice,skip,previewMatch

local function liveReport(refresh)
    if not preview and match and match==P.d.live and not P.uiHidden and not P.layout.draft then
        return P.buffReport(match,refresh)
    end
end

local function close()
    if InCombatLockdown() then return end
    if match then match.buffChecked=true end
    preview,previewMatch=nil,nil
    O.updateBuffReminder()
end

local function clearCast(b)
    b:SetAttribute("type1",nil)
    b:SetAttribute("unit",nil)
    b:SetAttribute("spell",nil)
    b.row=nil
    b:Hide()
end

-- A buff may arrive or a group spell may become unusable before the click.
local function beforeCast(b,button)
    if button~="LeftButton" or InCombatLockdown() then return end
    local _,_,missing=liveReport(true)
    local old=b.row
    if old and missing then
        for _,row in ipairs(P.buffRows(missing,choice)) do
            if row.unit=="player" and row.name==old.name then
                P.actions.note("Missing buff cast")
                return
            end
        end
    end
    b:SetAttribute("type1",nil)
end

-- Keep the strip centered as icons appear and disappear. Until the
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
    local grip=CreateFrame("Button",nil,f)
    f.grip=grip
    grip:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",6,4)
    grip:SetSize(controlSize,controlSize)
    UI.highlight(grip)
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function()
        if moving or InCombatLockdown() then return end
        moving="dragging"
        f:StartMoving()
    end)
    grip:SetScript("OnDragStop",function() stopDrag(true) end)
    grip:SetScript("OnHide",function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        stopDrag(false)
    end)
    local cast=CreateFrame("Button",nil,f,"SecureActionButtonTemplate")
    f.cast=cast
    UI.highlight(cast)
    cast:RegisterForClicks("LeftButtonDown","LeftButtonUp","RightButtonUp")
    cast:SetScript("PreClick",beforeCast)
    cast:SetScript("PostClick",function(self,button,down)
        if down or InCombatLockdown() then return end
        if button=="RightButton" and self.row and self.row.cycle then choice=choice+1 end
        O.updateBuffReminder()
    end)
    local post=O.makeReportButton("Buff report",f)
    f.post=post
    post:SetSize(controlSize,controlSize)
    post:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-36,4)
    post.buildReport=function() return liveReport(true) end
    post:SetScript("PostClick",function(self,button,down)
        if button~="LeftButton" or down or InCombatLockdown() then return end
        if self:GetAttribute("macrotext1") then close() else O.updateBuffReminder() end
    end)
    return f
end

local function toggleSkip()
    if InCombatLockdown() or preview then return end
    skip=not skip
    O.updateBuffReminder()
end

local function setTip(b,tip)
    if b.tip==tip then return end
    b.tip=tip
    if GameTooltip:IsOwned(b) then b:GetScript("OnEnter")(b) end
end

local function drawIcon(c,row,x)
    local border=row.own and "DA9597" or "996366"
    c:rect(x,pad,size,size,border,-2)
    local icon=c:inventoryIcon(x,pad,size,row.icon)
    icon:SetDesaturated(true)
    icon:SetVertexColor(1,.70,.70)
    if not row.unit then
        c:hit(x,pad,size,size,nil,row.name.."|n"..(preview and "Preview" or "Missing on you"))
        return
    end
    local b=frame.cast
    b.row=row
    local tip=row.name.."|nLeft-click to cast on yourself."
    if row.group then tip=tip.."|nGroup casts may consume a reagent." end
    if row.cycle then tip=tip.."|nRight-click to choose the next blessing." end
    setTip(b,tip)
    b:SetAttribute("spell",row.name)
    b:SetAttribute("unit",row.unit)
    b:SetAttribute("type1","spell")
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT",frame,"TOPLEFT",x,-pad)
    b:SetSize(size,size)
    b:Show()
end

local function draw(text,missing)
    local rows=P.buffRows(missing,choice,preview)
    local c,post=frame.ui,frame.post
    local span=#rows*(size+gap)-gap
    local width=math.max(128,span+2*pad)
    frame:SetSize(width,height)
    if not frame:IsShown() then place(frame) end
    c:begin()
    c:card(0,0,width,height,"bg",-8)
    local actionable=false
    for i,row in ipairs(rows) do
        drawIcon(c,row,(width-span)/2+(i-1)*(size+gap))
        if row.unit then actionable=true end
    end
    if not actionable then clearCast(frame.cast) end

    local y=height-controlSize-4
    c:rect(pad,y-4,width-2*pad,1,"line")
    local clock=preview and "Preview" or "Waiting for gates"
    if not preview and match.startsAt then
        clock=(match.estimatedStart and "Est. " or "Gates in ")..math.ceil(match.startsAt-time()).."s"
    end
    setTip(frame.grip,"Drag to move|n"..clock)
    c:icon("MoveCursor",12,y+6,14,"dim")
    if skip then c:card(36,y,controlSize,controlSize,"lossFill") end
    c:icon("BattleAlerts",42,y+6,14,skip and "red" or preview and "inactive" or "sub")
    if skip then c:icon("Close",51,y+13,10,"red") end
    if not preview then
        c:hit(36,y,controlSize,controlSize,toggleSkip,skip and "Keep showing reminders|nClick to undo Do not show again."
            or "Do not show again|nTurn off future reminders when this strip closes.")
    end
    local x=width-36-controlSize
    c:card(x,y,controlSize,controlSize,text and "primary" or "raised")
    c:icon("Chat",x+5,y+5,16,text and "white" or "dim")
    c:icon("Close",width-26,y+6,14,"sub")
    c:hit(width-32,y,controlSize,controlSize,close,preview and "Close preview" or "Dismiss for this battle")
    c:finish()
    setTip(post,text and ("Post reminder|n"..text) or "Preview only")
    O.setReportText(post,text)
    if text then post:Enable() else post:Disable() end
    post:Show()
    frame:Show()
end

function O.updateBuffReminder()
    if not RegisterStateDriver or InCombatLockdown() then return end
    if moving=="interrupted" then stopDrag(false) end
    local current=P.d.live
    local text,_,missing
    if not P.uiHidden and not P.layout.draft then
        text,_,missing=P.buffReport(current)
    end
    if preview and (text or P.uiHidden or P.layout.draft or
        (preview=="command" and current~=previewMatch) or
        (preview=="settings" and (not P.window:IsShown() or P.interface.pageName()~="settings"))) then
        preview,previewMatch=nil,nil
    end
    if match and (match~=current or not text) then
        if skip then
            P.cfg.buffReminder=false
            if P.window:IsShown() then P.refresh() end
            text,missing=nil,nil
        end
        match,skip=nil,nil
    end
    if not preview and not text then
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
    if not moving then draw(text,missing) end
end

function P.previewBuffReminder(mode)
    if InCombatLockdown() then
        print("PvP Arsenal • "..P.L("Preview the buff reminder after combat."))
        return
    end
    if mode=="command" and preview then return close() end
    if P.uiHidden then
        print("PvP Arsenal • "..P.L("Show the panels using the minimap button to preview buffs."))
        return
    end
    if match then return end
    preview=mode=="command" and "command" or "settings"
    previewMatch,choice=P.d.live,0
    O.updateBuffReminder()
end
