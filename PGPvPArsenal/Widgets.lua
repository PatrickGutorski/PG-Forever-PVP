local name,P=...
local UI={}
P.UI=UI
-- Live panels and Edit HUD use the same unscaled dimensions. Panel scale
-- is applied by the frame, never by individual labels or click targets.
UI.hud={
    title=14, body=12, value=13, detail=11, score=16,
    header=28, row=26, gap=4, inset=12, icon=16,
    strip=20, bar=2, rowInset=6, smallIcon=14,
}
local style=UI.hud
style.step=style.row+style.gap
style.titleX=style.inset+style.icon+style.rowInset
-- Independent secure controls must stay above HUD rows but below Blizzard windows.
function UI.hudLayer(frame,level)
    frame:SetFrameStrata("LOW")
    frame:SetFrameLevel(level)
end
UI.panelIcons={"BattleHUD","BattleAlerts","ThreatTracker"}
UI.media="Interface\\AddOns\\"..name.."\\Media\\"
local read=P.read
local items=C_Item or {}
UI.classes={"WARRIOR","HUNTER","MAGE","ROGUE","PRIEST","DRUID","WARLOCK","PALADIN","SHAMAN"}
UI.classNames={"Warrior","Hunter","Mage","Rogue","Priest","Druid","Warlock","Paladin","Shaman"}
UI.classColors={"c79c6e","abd473","69ccf0","fff569","ffffff","ff9140","b39ddb","f58cba","479cff"}
UI.classIndex={}
for i,k in ipairs(UI.classes) do UI.classIndex[k]=i end

-- Keep the established stat colors independent of the window palette.
local palette={mint="60e8c1",gold="ffd080",red="ff8995",blue="83bfff"}
-- Use scoreboard field names for both standalone values and inline WoW color codes.
UI.statColors={
    killingBlows="ff994d", honorableKills=palette.mint, deaths=palette.red,
    damageDone=palette.blue, healingDone=palette.mint, honorGained=palette.gold, rp=palette.mint, repGained="d6baff",
    games=palette.blue, wins=palette.mint, losses=palette.red, winRate=palette.mint, queue=palette.blue,
    marks=palette.blue, estimate=palette.gold, duration=palette.blue
}
function UI.statText(key,value)
    if value==nil or value=="—" then return "—" end
    return "|cff"..UI.statColors[key]..value.."|r"
end
UI.statIcons={
    killingBlows="Battle", honorableKills="Players", deaths="Close", damageDone="Battle",
    healingDone="Plus", honorGained="Honor", repGained="Ranks", rp="Ranks",
    games="Battle", wins="Check", losses="Close", winRate="Ranks", queue="Clock",duration="Clock"
}
local colors={}
local function rgb(key)
    local hex=UI.palette[key] or key
    if not colors[hex] then
        colors[hex]={tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255}
    end
    return unpack(colors[hex])
end
UI.rgb=rgb
local function place(obj,x,y,w,h)
    obj:ClearAllPoints()
    obj:SetPoint("TOPLEFT",x,-y)
    obj:SetSize(w,h)
    obj:Show()
end
function UI.canvas(f,square)
    return setmetatable({frame=f,pools={},square=square}, {__index=UI})
end
-- Each canvas grows to the largest view visited, then reuses regions on refresh.
local function nextRegion(self,key,make)
    local pool=self.pools[key]
    if not pool then pool={used=0}; self.pools[key]=pool end
    pool.used=pool.used+1
    if not pool[pool.used] then pool[pool.used]=make(self.frame) end
    return pool[pool.used]
end
function UI:begin()
    for _,pool in pairs(self.pools) do pool.used=0 end
end
function UI:finish()
    for _,pool in pairs(self.pools) do
        for i=pool.used+1,pool.prev or 0 do pool[i]:Hide() end
        pool.prev=pool.used
    end
end
-- HUD and journal share textures. Sample the opaque interior on the HUD
-- so the alpha masks around the journal corners stay outside its bounds.
local inset={Strip=.25,Card=.25,Tile=.25,Dusk=.025,Pines=.025,Basin=.025,Frost=.025,Isles=.025}
local function panelSize(w,h) return w>=64 and h>=64 end
local function texture(f) return f:CreateTexture(nil,"ARTWORK") end
function UI:art(file,x,y,w,h,color,layer,alpha)
    local t=nextRegion(self,"tex",texture)
    place(t,x,y,w,h)
    t:SetDrawLayer("ARTWORK",layer or 1)
    t:SetTexture(UI.media..file..".tga")
    -- Large background fills use the opaque center. UI:card adds the corners.
    local fill=panelSize(w,h) and (file=="Strip" or file=="Tile" or file=="Card")
    local edge=(self.square or fill) and inset[file] or 0
    t:SetTexCoord(edge,1-edge,edge,1-edge)
    t:SetVertexColor(rgb(color or "white"))
    t:SetAlpha(alpha or 1)
    return t
end
-- The dashboard, minimap and practice button share the same 32px badge.
function UI:helmet(x,y)
    local function layer(asset,size,order,r,g,b)
        local inset=(32-size)/2
        self:art(asset,x+inset,y+inset,size,size,"white",order):SetVertexColor(r,g,b)
    end
    layer("WheelDisc",32,-3,.03,.05,.09)
    layer("WheelDisc",30,-2,1,.76,.32)
    layer("WheelDisc",26,-1,.06,.10,.18)
    layer(UI.panelIcons[1],24,0,1,.90,.63)
end
-- Keep panel corners at a fixed size. Only stretch the opaque interior of
-- Tile.tga (64 x 64, 10 px radius). Include a small margin around its curve.
local corner,uv=9,12/64
local function panelEdge(ui,x,y,w,color,level,top,bottom,squareLeft)
    local left=squareLeft and 0 or corner
    if not squareLeft then
        ui:art("Tile",x,y,corner,corner,color,level):SetTexCoord(0,uv,top,bottom)
    end
    ui:art("Tile",x+left,y,w-left-corner,corner,color,level):SetTexCoord(uv,1-uv,top,bottom)
    ui:art("Tile",x+w-corner,y,corner,corner,color,level):SetTexCoord(1-uv,1,top,bottom)
end
function UI:card(x,y,w,h,color,level,squareLeft)
    if not self.square and panelSize(w,h) then
        color,level=color or "card",level or -5
        panelEdge(self,x,y,w,color,level,0,uv,squareLeft)
        panelEdge(self,x,y+h-corner,w,color,level,1-uv,1,squareLeft)
        local middle=self:art("Tile",x,y+corner,w,h-2*corner,color,level)
        middle:SetTexCoord(uv,1-uv,uv,1-uv)
        return middle
    end
    local style=w>h*5 and "Strip" or w>h*1.5 and "Card" or "Tile"
    return self:art(style,x,y,w,h,color or "card",level or -5)
end
function UI:bar(x,y,w,h,fraction,color,trackAlpha,fillAlpha)
    self:art("Strip",x,y,w,h,"track",-2,trackAlpha)
    if fraction and fraction>0 then self:art("Strip",x,y,math.max(2,w*math.min(fraction,1)),h,color or "mint",-1,fillAlpha) end
end
UI.objectiveBarHeight=style.bar
-- Animate only the highlight. Canvas refreshes reuse it without restarting the sweep.
local function moveSweep(f,elapsed)
    f.phase=(f.phase+elapsed/2)%1
    f:SetPoint("TOPLEFT",f.barX+f.travel*f.phase,-f.barY)
    f:SetAlpha(.7*math.min(1,f.phase*8,(1-f.phase)*8))
end
local function makeSweep(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:EnableMouse(false)
    local clear,bright=CreateColor(1,1,1,0),CreateColor(1,1,1,1)
    for i=1,2 do
        local t=f:CreateTexture(nil,"ARTWORK")
        t:SetColorTexture(1,1,1,1)
        t:SetPoint(i==1 and "LEFT" or "RIGHT")
        t:SetSize(28,UI.objectiveBarHeight)
        t:SetGradient("HORIZONTAL",i==1 and clear or bright,i==1 and bright or clear)
    end
    f:SetSize(56,UI.objectiveBarHeight)
    f.phase=0
    f:SetScript("OnUpdate",moveSweep)
    return f
end
function UI:flagSweep(x,y,width)
    local f=nextRegion(self,"sweeps",makeSweep)
    f.barX,f.barY,f.travel=x,y,width-56
    moveSweep(f,0)
    f:Show()
end
local function text(f) return f:CreateFontString(nil,"OVERLAY","GameFontHighlight") end
-- Measure the actual client font before abbreviating. Never abbreviate names
-- or change the full translations used for game events and tooltips.
function UI.fitTranslation(label,key)
    local options=P.shortLabels[P.locale]
    if not options or type(key)~="string" or (issecretvalue and issecretvalue(key)) then return end
    local brief=options[key]
    if brief and label:IsTruncated() then label:SetText(brief) end
end
function UI:label(x,y,w,h,value,size,color,align,shadow,verbatim)
    local l=nextRegion(self,"text",text)
    place(l,x,y,w,h)
    local key=value
    if not verbatim then value=P.L(value) end
    local font=P.font(value)
    if l:SetFont(font,size or 13,"")==false then l:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size or 13,"") end
    l:SetJustifyV("MIDDLE"); l:SetWordWrap(false)
    l:SetJustifyH(align or "LEFT")
    if shadow then
        l:SetShadowColor(0,0,0,.9)
        l:SetShadowOffset(1,-1)
    elseif l.hasBarShadow then
        l:SetShadowOffset(0,0)
    end
    l.hasBarShadow=shadow
    l:SetTextColor(rgb(color or "text"))
    l:SetText(tostring(value or "—"))
    if not verbatim then UI.fitTranslation(l,key) end
    return l
end
-- Only use on ordinary, readable text. Preserve a legible minimum on
-- narrow panels and prefer a familiar abbreviation over tiny lettering.
function UI.fitHudText(label,size,short)
    if not label:IsTruncated() then return end
    if short then
        label:SetText(P.L(short))
        if not label:IsTruncated() then return end
    end
    local font,_,flags=label:GetFont()
    if not font then return end
    for smaller=size-1,style.detail,-1 do
        label:SetFont(font,smaller,flags or "")
        if not label:IsTruncated() then break end
    end
end
-- A FontString that has displayed a restricted PvP value can remain
-- restricted after SetText. Keep it out of the shared, measured text pool.
function UI:scoreLabel(x,y,w,h,value,size,color,paint)
    if not paint then
        local label=self:label(x,y,w,h,value,size,color,"CENTER")
        UI.fitHudText(label,size)
        return
    end
    local label=nextRegion(self,"liveScores",text)
    place(label,x,y,w,h)
    label:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size,"")
    label:SetJustifyV("MIDDLE")
    label:SetJustifyH("CENTER")
    label:SetWordWrap(false)
    label:SetTextColor(rgb(color or "text"))
    if not paint(label) then label:SetText(value) end
end
local function fade(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
local function enter(self)
    if not self.tip then return end
    GameTooltip:SetOwner(self,type(self.tipAnchor)=="string" and self.tipAnchor or "ANCHOR_CURSOR")
    if type(self.tip)=="function" then self.tip(GameTooltip)
    else UI.tooltip.text(GameTooltip,self.tip,self.action) end
    GameTooltip:Show()
end
function UI.highlight(b)
    local t=b:CreateTexture(nil,"HIGHLIGHT")
    t:SetAllPoints()
    t:SetColorTexture(.55,.84,1,.09)
    b:SetScript("OnEnter",enter)
    b:SetScript("OnLeave",fade)
    b:SetScript("OnHide",fade)
    return t
end
local function hotspot(f)
    local b=CreateFrame("Button",nil,f)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    UI.highlight(b)
    b:SetScript("OnClick",function(self,btn)
        if not self.action then return end
        local source=f==P.hud and "Battle HUD" or f==P.announcementPanel and "Battle Alerts"
            or f==P.world.panel and "Threat Tracker" or f==P.teams and "Team composition"
            or f==P.window and "Dashboard "..P.interface.pageName() or "Addon"
        P.actions.note(source..(btn=="RightButton" and " right-click" or " click"))
        fade(self)
        self.action(btn)
    end)
    return b
end
-- Keep timer clicks above the full-row wheel launcher, even when disabled.
local function reportHotspot(f)
    local b=hotspot(f)
    UI.hudLayer(b,4)
    return b
end
function UI:hit(x,y,w,h,fn,tip,overRow)
    local b=nextRegion(self,overRow and "reportHits" or "hits",overRow and reportHotspot or hotspot)
    b.action,b.tip=fn,tip
    place(b,x,y,w,h)
    if GameTooltip:IsOwned(b) then
        if tip then enter(b) else fade(b) end
    end
    return b
end
-- Keep the menu separate from the page canvas so an automatic
-- refresh cannot replace a row under the cursor.
local function newFilterMenu(f)
    local menu=CreateFrame("Frame",nil,f)
    menu:Hide()
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(f:GetFrameLevel()+10)
    menu:EnableMouse(true)
    menu.ui=UI.canvas(menu)
    local sub=CreateFrame("Frame",nil,menu)
    menu.submenu=sub
    sub:Hide()
    sub:EnableMouse(true)
    sub.ui=UI.canvas(sub)
    sub:SetScript("OnHide",function(self)
        if self.ownerRow then self.ownerRow:UnlockHighlight() end
        self.ownerRow,self.pending=nil,nil
    end)
    sub:SetScript("OnUpdate",function(self)
        if not menu:IsMouseOver() and not self:IsMouseOver() then self:Hide() end
    end)
    menu:SetScript("OnEvent",function(self)
        if sub:IsShown() and sub:IsMouseOver() then return end
        if not self:IsMouseOver() and not f.filterButton:IsMouseOver() then self:Hide() end
    end)
    menu:SetScript("OnShow",function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
    menu:SetScript("OnHide",function(self)
        sub:Hide()
        self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    end)
    return menu
end
-- Each window shares one menu across dropdowns, anchored to the active button.
function UI:filterMenu(trigger,width,height,offset)
    local f=self.frame
    local menu=f.filterMenu
    if not menu then
        menu=newFilterMenu(f)
        f.filterMenu=menu
    elseif menu:IsShown() then
        menu:Hide()
        if f.filterButton==trigger then return end
    end
    f.filterButton=trigger
    menu:SetSize(width,height)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT",trigger,"BOTTOMLEFT",offset,-4)
    return menu
end

local function paintPercent(s,value)
    s.readout:SetText(value.."%")
    s.fill:SetWidth(math.max(1,s.travel*(value-s.low)/(s.high-s.low)))
end
local function makeSlider(parent)
    local s=CreateFrame("Slider",nil,parent)
    s:SetOrientation("HORIZONTAL")
    s:EnableMouse(true)
    s:SetValueStep(1)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local thumb=s:CreateTexture(nil,"OVERLAY")
    thumb:SetTexture(UI.media.."Disc.tga")
    thumb:SetSize(18,18)
    thumb:SetVertexColor(rgb("violet"))
    s:SetThumbTexture(thumb)
    s.pending=false
    s:SetScript("OnValueChanged",function(self,value)
        if self.syncing then return end
        self.pending=math.floor(value+.5)
        paintPercent(self,self.pending)
        if self.preview then self.preview(self.pending) end
    end)
    -- Commit on release so a dashboard resize cannot move the track during a drag.
    s:SetScript("OnMouseUp",function(self,button)
        if button~="LeftButton" or not self.pending then return end
        local value=self.pending
        self.pending=false
        self.commit(value)
    end)
    s:SetScript("OnHide",function(self) self.pending=false end)
    return s
end
function UI:percentSlider(x,y,w,low,high,value,readout,commit,preview)
    local s=nextRegion(self,"sliders",makeSlider)
    s.readout,s.commit,s.preview,s.travel=readout,commit,preview,w-18
    self:rect(x+9,y+13,s.travel,6,"track",-2)
    s.fill=self:rect(x+9,y+13,s.travel,6,"accent",-1)
    -- An automatic refresh can reuse the canvas while the thumb is moving.
    if not s.pending or s.low~=low or s.high~=high then
        s.syncing=true
        s.low,s.high,s.pending=low,high,false
        s:SetMinMaxValues(low,high)
        s:SetValue(value)
        place(s,x,y,w,32)
        s.syncing=false
    end
    paintPercent(s,s.pending or value)
end
-- A POI tile is shared by the score, objective row, dashboard and previews.
local poiTiles={}
function UI.mapIcon(atlas,index,object,kit)
    local lookup=C_Texture and C_Texture.GetAtlasInfo
    if type(atlas)=="string" and atlas~="" and lookup then
        if type(kit)=="string" and kit~="" then
            local full=kit.."-"..atlas
            if read(lookup,full) then return {atlas=full} end
        end
        if read(lookup,atlas) then return {atlas=atlas} end
    end
    if type(index)~="number" or index<0 then return end
    local coords=C_Minimap and C_Minimap.GetPOITextureCoords or GetPOITextureCoords
    if object then coords=GetObjectIconTextureCoords end
    if not coords then return end
    local tiles=poiTiles[coords]
    if not tiles then tiles={}; poiTiles[coords]=tiles end
    if tiles[index] then return tiles[index] end
    local l,r,t,b=read(coords,index)
    if l and r and t and b and r>l and b>t then
        local file=object and "Interface\\Minimap\\ObjectIcons" or "Interface\\Minimap\\POIIcons"
        tiles[index]={file=file,uv={l,r,t,b}}
        return tiles[index]
    end
end
-- Reuse Blizzard's class sheet for the tracker and gear filters.
function UI:classIcon(token,x,y,size)
    local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]
    local icon=self:art("Strip",x,y,size,size,"white")
    if coords then
        icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        icon:SetTexCoord(unpack(coords))
    else
        icon:SetTexture("Interface\\Icons\\ClassIcon_"..token)
        icon:SetTexCoord(.07,.93,.07,.93)
    end
end
function UI:icon(name,x,y,size,color)
    if type(name)=="table" then
        local t=nextRegion(self,"tex",texture)
        local pad=math.floor(size*.12)
        place(t,x-pad,y-pad,size+pad*2,size+pad*2)
        t:SetDrawLayer("ARTWORK",1)
        t:SetVertexColor(1,1,1)
        t:SetAlpha(1)
        if name.atlas then t:SetAtlas(name.atlas,false)
        else
            t:SetTexture(name.file)
            if name.uv then t:SetTexCoord(unpack(name.uv)) else t:SetTexCoord(0,1,0,1) end
        end
        return t
    end
    return self:art(name,x-size*.16,y-size*.16,size*1.32,size*1.32,color or "sub")
end
-- Only for ordinary text. Restricted player names and live scoreboard
-- values must go straight to their font strings without a measurement.
function UI:hudLabel(x,y,w,h,value,size,color,align,short,shadow)
    local label=self:label(x,y,w,h,value,size,color,align,shadow)
    UI.fitHudText(label,size,short)
    return label
end
function UI:hudRow(x,y,w,index,selected)
    local tint=selected and "active" or index%2==1 and "card" or "nav"
    self:rect(x,y,w,style.row,tint,-5)
end
function UI:objectiveHighlight(x,y,w,h,tint)
    if not tint then return end
    self:rect(x,y,w,h,tint,-4,.12)
    -- Keep both edges clear of the callout button and its protected hit area.
    self:rect(x-5,y+3,3,h-6,tint,-3)
    self:rect(x+w+2,y+3,3,h-6,tint,-3)
end
-- Center the icon and the measured text together over the value's cell.
function UI:compactStatTitle(x,y,w,key,title,tint,size,h)
    size=size or 11
    h=h or size+6
    local offset=size+(size>11 and 7 or 4)
    local label=self:hudLabel(x+offset,y,w-offset,h,title,size,tint or "sub","CENTER")
    local group=offset+math.min(w-offset,label:GetStringWidth())
    self:icon(self.statIcons[key],x+(w-group)/2,y+(h-size)/2,size,tint or self.statColors[key])
end
function UI:rowIndicator(left,y,height,tint)
    self:art("Strip",left+style.rowInset,y+3,2,height-6,tint)
end
UI.panelHeaderHeight=style.header
function UI:panelHeader(y,w,icon,title,count,muted)
    local h=UI.panelHeaderHeight
    self:card(0,y,w,h,"raised",-4)
    self:icon(icon,style.inset,y+(h-style.icon)/2,style.icon,muted and "dim" or "mint")
    self:hudLabel(style.titleX,y,w-100,h,title,style.title,"text")
    self:label(w-60,y,60-style.inset,h,count,style.value,"sub","RIGHT")
    return y+h+style.gap
end
local function itemData(key)
    local n,link,q=read(items.GetItemInfo or GetItemInfo,key)
    return n,link,q
end
function UI.itemID(key)
    if type(key)=="number" then return key end
    if not key then return end
    local id=tonumber(key:match("item:(%d+)") or key)
    if id then return id end
    return (read(items.GetItemInfoInstant or GetItemInfoInstant,key))
end
UI.ownedColor="62ed88"
UI.ownedLabel="|cff"..UI.ownedColor.."Owned|r"
local quality={[0]="999999","ffffff","1eff00","409aff","c480ff","ff9e38","e6cc80","72d5ff"}
local requested={}
function UI.requestItem(id)
    if requested[id] or not items.RequestLoadItemDataByID then return false end
    requested[id]=true
    read(items.RequestLoadItemDataByID,id)
    return true
end
function UI.itemLoaded(id)
    if id and requested[id]==true then
        requested[id]="finished"
        P.analytics.detailRevision=(P.analytics.detailRevision or 0)+1
    end
end
function UI:inventoryIcon(x,y,size,icon,border)
    if border then self:art("Tile",x,y,size,size,border,-2) end
    local t=nextRegion(self,"item",texture)
    place(t,x+2,y+2,size-4,size-4)
    t:SetTexture(icon or 134400)
    t:SetTexCoord(.07,.93,.07,.93)
    t:SetDrawLayer("ARTWORK",1)
    t:SetAlpha(1)
    t:SetDesaturated(false)
    return t
end
function UI:item(x,y,size,key,slot,live,borderless)
    local id=UI.itemID(key)
    local icon,n,link,q
    if id then
        n,link,q=itemData(id)
        icon=read(items.GetItemIconByID or GetItemIcon,id)
        if not n then UI.requestItem(id) end
    end
    local border=quality[q] or "track"
    self:inventoryIcon(x,y,size,icon,not borderless and not P.rewards.isMark(id) and border)
    local savedLink=type(key)=="string" and key:find("|Hitem:") and key or nil
    local function equipped()
        return id and live and slot and read(GetInventoryItemID,"player",slot)==id
    end
    local function click(button)
        if button~="LeftButton" or not IsShiftKeyDown() then return end
        local itemLink=(equipped() and read(GetInventoryItemLink,"player",slot)) or savedLink or link
        if not itemLink and id then
            local _,loadedLink=itemData(id)
            itemLink=loadedLink
        end
        if itemLink then
            if ChatEdit_InsertLink then ChatEdit_InsertLink(itemLink)
            elseif HandleModifiedItemClick then HandleModifiedItemClick(itemLink) end
        end
    end
    if self.readOnly then return n,border end
    local hover=self:hit(x,y,size,size,click,function(tip)
        if equipped() then
            if tip.SetInventoryItem and pcall(tip.SetInventoryItem,tip,"player",slot) then return end
        end
        if id then
            -- A saved link preserves enchants. WoW can also load an uncached
            -- item directly from its item string before GetItemInfo is ready.
            local itemLink=savedLink or link or ("item:"..id)
            if pcall(tip.SetHyperlink,tip,itemLink) then return end
        end
        UI.tooltip.title(tip,id and ("Item #"..id) or tostring(key))
        UI.tooltip.line(tip,id and "Item data unavailable" or "Use an item link or ID to see equipment details.")
    end)
    return n,border,hover.tip,click
end
-- A solid fill with no implicit rounding, insets or inherited layout.
function UI:rect(x,y,w,h,tint,layer,opacity)
    local t=self:art("Strip",x,y,w,h,tint or "white",layer or -5,opacity)
    t:SetTexCoord(.25,.75,.25,.75)
    return t
end
