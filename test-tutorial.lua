-- Simulate independent logins with only the account's SavedVariables shared.
local db,P,T,env,tickers,combat
local function login(name)
    env=setmetatable({ForeverPvPDB=db},{__index=_G})
    env._G=env
    env.loadfile=function(path) return setfenv(assert(loadfile(path)),env) end
    P=env.loadfile("test.lua")("design-tests")
    T=P.tutorial
    env.UnitName=function() return name or "Player" end
    env.InCombatLockdown=function() return combat end
    tickers=0
    env.C_Timer.NewTicker=function(_,fn) if fn==P.tick then tickers=tickers+1 end end
    local function forbidden() error("Practice attempted to send a message") end
    env.ChatFrame_OpenChat,env.SendChatMessage=forbidden,forbidden
    env.SecureHandlerWrapScript=forbidden
    env.SetCursor,env.ClearCursor=forbidden,forbidden
    env.TargetUnit,env.TargetByName,env.PingLocation=forbidden,forbidden,forbidden
    env.event("PLAYER_LOGIN")
    env.event("PLAYER_ENTERING_WORLD",true,false)
    db=P.db
end
-- Check both short and multiline prompts against the actual card bounds.
local function checkInstruction()
    local pools=T.frame.ui.pools
    local left,top,right,bottom=math.huge,math.huge,0,0
    for _,t in ipairs(pools.tex) do
        if t:IsShown() and t.tint==P.UI.palette.raised:lower() then
            left,top=math.min(left,t.x),math.min(top,-t.y)
            right,bottom=math.max(right,t.x+t.width),math.max(bottom,-t.y+t.height)
        end
    end
    local first,last=math.huge,0
    for _,l in ipairs(pools.text) do
        if l:IsShown() and -l.y>=top and -l.y<bottom and l.x<right then
            assert(l.x>=left+12 and l.x+l.width<=right-12)
            first,last=math.min(first,-l.y),math.max(last,-l.y+l.height)
        end
    end
    assert(first>top and first-top==bottom-last,"Tutorial instruction is off center")
end
local function checkPreview()
    local f=T.preview
    local top=-f.y
    assert(T.heading:IsShown() and f.x>350 and f.x+f.width<T.frame.width)
    assert(top+f.height<=T.frame.height and top+f.height>=T.frame.height-24)
    if T.hud:IsShown() then assert(62+T.hud.height<top) end
    for _,panel in ipairs({T.alerts,T.minimap,T.dashboard,T.buffButton}) do
        if panel:IsShown() then assert(-panel.y+panel.height<top) end
    end
end
local function locked(step)
    assert(T.active and T.frame:IsShown() and db.tutorialStep==step)
    if step<=11 then checkInstruction() end
    assert(T.buffButton:IsShown()==(step>=11))
    assert(T.minimap:IsShown()==(step==10))
    assert(not T.dashboard:IsShown() or step==10)
    assert(not T.target:IsShown() or step==9)
    if T.preview:IsShown() then checkPreview() end
    assert(T.alerts:IsShown()==(step==7))
    assert(T.hud:IsShown()==(step~=7 and not T.teams:IsShown() and not (step==10 and T.helmet.alpha==.65)))
    assert(not T.teams:IsShown() or step==8)
    assert(not P.d and not P.minimap and not P.hud and not P.window and not P.layout.draft)
    assert(not next(db.characters) and not next(db.settings) and tickers==0)
end
local function click(f,button)
    local hits=f.ui.pools.hits
    assert(hits and hits.used==1)
    local b=hits[1]
    assert(f:IsShown() and b:IsShown())
    if T.active and db.tutorialStep then assert(T.outline.x==b,"Border missed the required button") end
    b.scripts.OnClick(b,button or "LeftButton")
end
local function label(f,value)
    for _,l in ipairs(f.ui.pools.text) do
        if l:IsShown() and l.text==value then return true end
    end
end
local function helmet(button)
    assert(T.minimap:IsShown() and T.helmet:IsShown() and T.outline.x==T.helmet)
    T.helmet.scripts.OnClick(T.helmet,button)
end
local function watchKeys()
    local menu=T.wheel.menu
    function menu:EnableKeyboard(value) self.keyboard=value end
    function menu:SetPropagateKeyboardInput(value) self.propagate=value end
    return function(key)
        menu.propagate=nil
        menu.scripts.OnKeyDown(menu,key)
        return rawget(menu,"propagate")
    end
end
local function wheel(i)
    click(T.hud)
    assert(T.wheel.menu:IsShown())
    assert(T.outline.x==(db.tutorialStep==5 and T.wheel.choices[3] or T.keycap))
    local b=T.wheel.choices[i]
    b.scripts.OnClick(b,"LeftButton")
    assert(not T.wheel.menu:IsShown())
end
login()
locked(1)
local smallHeight=T.hud.height
for _,cmd in ipairs({"","settings","edit","testalert","tutorial","session","export","hud","threats","minimap"}) do
    env.SlashCmdList.FOREVERPVPCONTROL(cmd)
    locked(1)
end
assert(not T.frame.scripts.OnDragStart)
local resets=0
env.ResetCursor=function() resets=resets+1 end
click(T.hud,"RightButton")
locked(1)
assert(resets==0)
click(T.hud)
locked(2)
assert(resets==1)
env.GetCursorInfo=function() return "item" end
assert(label(T.hud,"Estimate") and not T.preview:IsShown())
click(T.hud)
locked(3)
assert(resets==1)
env.GetCursorInfo=nil
local preview=T.preview
assert(preview:IsShown() and T.heading:IsShown() and label(preview,"Instance chat preview"))
assert(preview.ui.pools.text[2].text:match("^Estimated %d+:%d+ left"))
local startY=preview.y
local update=preview.scripts.OnUpdate
update(preview,.25)
assert(preview.y>startY and preview.alpha==1)
checkPreview()
local initialWidth=preview.progress.width
update(preview,4.5)
assert(preview.progress.width<initialWidth and preview.alpha>0 and preview.alpha<1)
update(preview,.25)
assert(not preview:IsShown() and T.heading:IsShown())
env.SpellIsTargeting=function() return true end
click(T.hud)
locked(4)
assert(resets==1)
env.SpellIsTargeting=nil
assert(label(T.hud,"Lumber Mill") and label(T.hud,"00:28"))
click(T.hud)
locked(5)
update(preview,.25)
checkPreview()
assert(label(preview,"Lumber Mill contested by Horde") and label(preview,"00:28 remaining"))
update(preview,5)
wheel(7) -- Cancel
locked(5)
wheel(2) -- Wrong count
locked(5)
assert(not preview:IsShown())
env.event("PLAYER_LOGOUT")
combat=true
login("Alt")
assert(not T.frame:IsShown() and db.tutorialStep==5 and tickers==0)
combat=false
T.frame.scripts.OnEvent(T.frame,"PLAYER_REGEN_ENABLED")
locked(5)
local press=watchKeys()
local menu=T.wheel.menu
assert(label(T.frame,"Left-click Stables, then press 3"))
assert(press("3")==nil) -- Closed wheel
click(T.hud)
assert(menu.keyboard and menu.propagate and T.wheel.choices[6].shortcut.text=="C")
assert(press("W") and menu:IsShown())
env.IsModifierKeyDown=function() return true end
assert(press("3") and menu:IsShown())
env.IsModifierKeyDown=nil
env.GetCurrentKeyBoardFocus=function() return {} end
assert(press("3") and menu:IsShown())
env.GetCurrentKeyBoardFocus=nil
assert(press("4")==false and not menu:IsShown())
locked(5)
click(T.hud)
assert(press("3")==false and not menu:IsShown())
locked(6)
assert(label(T.frame,"Left-click Stables again, then press C"))
assert(T.preview:IsShown() and label(T.preview,"ST - 3 incoming"))
T.preview.scripts.OnUpdate(T.preview,2)
wheel(3)
locked(6)
assert(press("C")==nil)
click(T.hud)
assert(T.outline.x==T.keycap and label(T.frame,"Keyboard required"))
T.wheel.choices[6].scripts.OnClick()
locked(6)
assert(menu:IsShown() and T.wheel.detail.text=="Press C" and label(T.preview,"ST - 3 incoming"))
env.IsModifierKeyDown=function() return true end
assert(press("C") and menu:IsShown())
env.IsModifierKeyDown=nil
assert(press("C")==false and not menu:IsShown())
locked(7)
assert(label(T.alerts,"Clear") and label(T.alerts,"2 Incoming"))
assert(T.preview.age==0 and label(T.preview,"ST clear") and not label(T.preview,"ST - 3 incoming"))
assert(not T.alerts.ui.practiceMuted)
T.preview.scripts.OnUpdate(T.preview,.25)
checkPreview()
assert(-T.alerts.y>T.frame.height/2 and -T.alerts.y+T.alerts.height==-T.preview.y-12)
click(T.alerts)
locked(7)
assert(T.alerts.ui.practiceMuted and label(T.alerts,"2 Incoming"))
click(T.alerts)
locked(8)
assert(T.hud:IsShown() and not T.teams:IsShown())
click(T.hud)
locked(8)
assert(T.teams:IsShown() and label(T.teams,"Team composition"))
assert(label(T.teams,"Alliance") and label(T.teams,"Horde") and label(T.teams,"Mage"))
assert(not P.teams and not P.teamRows)
-- Resume an interrupted modal from its launcher, then dismiss the sample.
login()
locked(8)
click(T.hud)
locked(8)
click(T.teams)
locked(9)
assert(not T.teams:IsShown() and label(T.hud,"Threat Tracker"))
assert(label(T.hud,"Bloodrage") and label(T.hud,"Targets you"))
assert(not T.preview:IsShown() and not P.world.targets[1] and not T.target:IsShown() and not T.ping:IsShown())
click(T.hud,"RightButton")
locked(9)
click(T.hud)
locked(9)
assert(not T.preview:IsShown() and label(T.frame,"Outside combat, click your target"))
assert(T.target:IsShown() and not T.ping:IsShown() and label(T.target,"Your target") and label(T.target,"Bloodrage"))
assert(T.target.x>350 and -T.target.y>62+T.hud.height and T.target.alpha==0)
T.target.scripts.OnUpdate(T.target,.3)
assert(T.target.alpha==1 and not T.target.scripts.OnUpdate)
click(T.hud)
locked(10)
assert(label(T.frame,"Minimap controls") and not P.world.targets[1])
assert(label(T.preview,"Practice ping") and label(T.preview,"Information ping on Bloodrage"))
local function smallHUD()
    assert(T.hud:IsShown() and T.hud.height==smallHeight and label(T.hud,"Arathi Basin"))
    assert(not T.target:IsShown() and not label(T.hud,"Threat Tracker") and not label(T.hud,"Bloodrage"))
    assert(not T.hud.ui.pools.hits or T.hud.ui.pools.hits.used==0)
end
smallHUD()
assert(T.ping:IsShown() and T.ping.x==T.preview)
T.preview.scripts.OnUpdate(T.preview,.4)
checkPreview()
assert(T.ping.pulse.width>20 and T.ping.pulse.alpha>0)
T.preview.scripts.OnUpdate(T.preview,5)
assert(T.heading:IsShown() and label(T.frame,"Minimap practice"))
assert(not T.ping:IsShown() and not T.target:IsShown())
assert(label(T.frame,"Step 10 / 11") and not T.dashboard:IsShown())
helmet("RightButton")
locked(10)
assert(not T.dashboard:IsShown() and T.helmet.alpha==1)
helmet("LeftButton")
locked(10)
smallHUD()
assert(T.dashboard:IsShown() and label(T.dashboard,"Forever PvP dashboard"))
assert(label(T.frame,"Right-click the helmet to hide"))
helmet("LeftButton")
assert(T.dashboard:IsShown() and T.hud:IsShown())
helmet("RightButton")
locked(10)
assert(label(T.frame,"HUD hidden") and T.helmet.alpha==.65)
assert(not T.dashboard:IsShown() and not T.target:IsShown() and not T.hud:IsShown())
helmet("LeftButton")
locked(10)
assert(not T.hud:IsShown() and not P.uiHidden)
-- An interrupted minimap lesson always starts with the practice HUD visible.
login()
locked(10)
smallHUD()
assert(T.hud:IsShown() and not T.dashboard:IsShown() and T.helmet.alpha==1)
assert(not T.preview:IsShown() and not T.ping:IsShown())
helmet("LeftButton")
helmet("RightButton")
helmet("RightButton")
locked(11)
assert(not T.dashboard:IsShown() and not T.minimap:IsShown() and T.hud:IsShown())
assert(label(T.frame,"Step 11 / 11") and label(T.frame,"Request missing buffs") and not P.uiHidden)
assert(label(T.hud,"3 / 5 buffed") and label(T.hud,"4 / 5 buffed"))
local request="Please buff: Fortitude (2), Mark (1)"
local function post()
    local b=T.buffButton
    assert(b:IsShown() and T.outline.x==b and T.outline:IsShown())
    assert(b.alpha==1 and b.summary.text==request and not rawget(b,"macrotext1"))
    function b:Enable() self.enabled=true end
    function b:Disable() self.enabled=false end
    b.scripts.OnClick(b,"RightButton")
    assert(not b.scripts.OnUpdate and not T.preview:IsShown())
    b.scripts.OnClick(b,"LeftButton")
    assert(not T.outline:IsShown() and label(T.frame,"Watch the bars fill as your team"))
    assert(T.preview:IsShown() and label(T.preview,"Instance chat preview") and label(T.preview,request))
    assert(T.preview.x>350 and b.x>350 and not b.scripts.PreClick and not b.scripts.PostClick)
    return b
end
local reminder=post()
reminder.scripts.OnUpdate(reminder,.9)
assert(reminder.summary.text=="Please buff: Fortitude (1), Mark (1)")
locked(11)
-- A reload midway through practice restores the original request.
login()
locked(11)
reminder=post()
reminder.scripts.OnUpdate(reminder,1.7)
assert(reminder.enabled and reminder.summary.text=="Please buff: Mark (1)")
assert(label(T.hud,"5 / 5 buffed") and label(T.hud,"4 / 5 buffed"))
reminder.scripts.OnClick(reminder,"LeftButton")
assert(reminder.age==1.7 and label(T.preview,request))
locked(11)
reminder.scripts.OnUpdate(reminder,.8)
locked(12)
assert(label(T.frame,"Ready for battle") and T.outline:IsShown() and not P.uiHidden)
assert(reminder.enabled==false and reminder.alpha==.6 and reminder.summary.text=="No buffs missing")
assert(not reminder.scripts.OnUpdate and not label(T.hud,"4 / 5 buffed"))
assert(T.preview:IsShown() and label(T.preview,request))
T.preview.scripts.OnUpdate(T.preview,5)
assert(not T.preview:IsShown() and label(T.frame,"Buff reminder practice"))
login()
locked(12)
assert(T.buffButton.summary.text=="No buffs missing")
assert(not T.preview:IsShown() and not T.ping:IsShown())
click(T.frame)
assert(not T.active and not T.frame:IsShown() and not db.tutorialStep)
assert(tickers==1 and P.minimap:IsShown() and P.hud:IsShown() and not P.d.live and #P.d.matches==0)
assert(not P.cfg.mapViews and not P.cfg.announcementsMuted and not P.cfg.playerPing)
env.SlashCmdList.FOREVERPVPCONTROL("")
assert(P.window:IsShown())
env.event("PLAYER_LOGOUT")
login("Alt")
assert(not T.active and not T.frame and P.d and tickers==1)
-- A replay is optional and cannot change saved completion or start a second ticker.
env.SlashCmdList.FOREVERPVPCONTROL("tutorial")
assert(T.active and not db.tutorialStep)
click(T.frame)
assert(not T.active and not db.tutorialStep and tickers==1)
-- Only the mandatory C lesson overrides mouse-only mode during practice.
P.cfg.wheelMouseOnly=true
env.SlashCmdList.FOREVERPVPCONTROL("settings")
assert(P.window:IsShown())
env.SlashCmdList.FOREVERPVPCONTROL("tutorial")
assert(not P.window:IsShown())
press=watchKeys()
for i=1,4 do click(T.hud) end
assert(label(T.frame,"Left-click Stables, then click 3"))
click(T.hud)
assert(T.wheel.menu.keyboard==false and T.wheel.choices[6].shortcut.text=="")
assert(press("3") and T.wheel.menu:IsShown())
T.wheel.choices[3].scripts.OnClick()
assert(label(T.frame,"Left-click Stables again, then press C"))
click(T.hud)
assert(T.wheel.menu.keyboard and T.outline.x==T.keycap)
T.wheel.choices[6].scripts.OnClick()
assert(T.wheel.menu:IsShown() and not T.alerts:IsShown())
assert(press("C")==false)
assert(T.alerts:IsShown() and P.cfg.wheelMouseOnly)
click(T.alerts)
click(T.alerts)
click(T.hud)
click(T.teams)
assert(label(T.hud,"Threat Tracker"))
click(T.hud)
click(T.hud)
assert(T.ping:IsShown() and T.preview:IsShown())
helmet("LeftButton")
assert(T.dashboard:IsShown() and not P.window:IsShown())
smallHUD()
checkPreview()
helmet("RightButton")
assert(not T.preview:IsShown() and not T.ping:IsShown() and not T.hud:IsShown())
assert(P.hud:IsShown() and not P.uiHidden and not P.window:IsShown())
helmet("RightButton")
assert(T.hud:IsShown() and not T.minimap:IsShown() and not T.dashboard:IsShown() and not P.window:IsShown())
local before=P.cfg.buffReminder
reminder=post()
reminder.scripts.OnUpdate(reminder,3)
assert(reminder.enabled==false and not db.tutorialStep and P.cfg.buffReminder==before)
local finish=T.outline.x
finish.scripts.OnClick(finish,"LeftButton")
assert(not T.active and P.window:IsShown() and label(P.window,"Replay tutorial"))
assert(not db.tutorialStep and tickers==1)
env.SlashCmdList.FOREVERPVPCONTROL("tutorial")
assert(not T.minimap:IsShown() and not T.dashboard:IsShown() and not T.target:IsShown())
assert(not T.buffButton:IsShown() and not T.preview:IsShown())
click(T.frame)
assert(not T.active and P.window:IsShown())
