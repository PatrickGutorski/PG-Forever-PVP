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
    env.event("PLAYER_LOGIN")
    env.event("PLAYER_ENTERING_WORLD",true,false)
    db=P.db
end
local function locked(step)
    assert(T.active and T.frame:IsShown() and db.tutorialStep==step)
    assert(not P.d and not P.minimap and not P.hud and not P.window and not P.layout.draft)
    assert(not next(db.characters) and not next(db.settings) and tickers==0)
end
local function click(f,button)
    local hits=f.ui.pools.hits
    assert(hits and hits.used==1)
    local b=hits[1]
    assert(b:IsShown())
    b.scripts.OnClick(b,button or "LeftButton")
end
local function label(f,value)
    for _,l in ipairs(f.ui.pools.text) do
        if l:IsShown() and l.text==value then return true end
    end
end
local function wheel(i)
    click(T.hud)
    assert(T.wheel.menu:IsShown())
    local b=T.wheel.choices[i]
    b.scripts.OnClick(b,"LeftButton")
    assert(not T.wheel.menu:IsShown())
end
login()
locked(1)
for _,cmd in ipairs({"","settings","edit","testalert","tutorial","session","export","hud","threats","minimap"}) do
    env.SlashCmdList.FOREVERPVPCONTROL(cmd)
    locked(1)
end
click(T.hud,"RightButton")
locked(1)
click(T.hud)
locked(2)
assert(label(T.hud,"Estimate"))
click(T.hud)
locked(3)
assert(T.alerts.height>28)
click(T.hud)
locked(4)
assert(label(T.hud,"Lumber Mill") and label(T.hud,"00:28"))
click(T.hud)
locked(5)
assert(label(T.alerts,"Lumber Mill"))
wheel(7) -- Cancel
locked(5)
wheel(2) -- Wrong count
locked(5)
env.event("PLAYER_LOGOUT")
combat=true
login("Alt")
assert(not T.frame:IsShown() and db.tutorialStep==5 and tickers==0)
combat=false
T.frame.scripts.OnEvent(T.frame,"PLAYER_REGEN_ENABLED")
locked(5)
wheel(3)
locked(6)
assert(label(T.alerts,"3 Incoming"))
wheel(3)
locked(6)
wheel(6)
locked(7)
assert(label(T.alerts,"Clear") and not label(T.alerts,"3 Incoming"))
click(T.alerts)
locked(8)
login()
locked(8)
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
