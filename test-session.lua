-- Load a fresh addon and client mock for every login, carrying only SavedVariables.
local now,honor,rp,step,bg=1700000000,500,0,100,false
local P,emit,hooks
local function login(reload,delay,skipLogout)
    if emit and not skipLogout then emit("PLAYER_LOGOUT") end
    now=now+(delay or 0)
    local env=setmetatable({ForeverPvPDB=P and P.db or {version=1,characters={},settings={}}},{__index=_G})
    env._G=env
    env.loadfile=function(path) return setfenv(assert(loadfile(path)),env) end
    P=env.loadfile("test.lua")("design-tests")
    env.time=function(d) return d and os.time(d) or now end
    env.GetInstanceInfo=function() return "Warsong Gulch",bg and "pvp" or "none",nil,nil,nil,nil,nil,489 end
    env.C_CurrencyInfo.GetCurrencyInfo=function(id) return {quantity=id==1792 and honor or rp} end
    env.C_MajorFactions={GetMajorFactionData=function()
        return {renownLevel=6,renownReputationEarned=step,renownLevelThreshold=1650}
    end}
    hooks={}
    env.Logout,env.Quit=function() end,function() end
    env.hooksecurefunc=function(name,callback) hooks[name]=callback end
    emit=env.event
    emit("PLAYER_LOGIN")
    assert(not P.start)
    emit("PLAYER_ENTERING_WORLD",not reload,reload)
end

login(false)
login(true)
assert(not P.start and not P.earned)
now,bg=now+100,true
emit("PLAYER_ENTERING_WORLD",false,false)
local start=now
assert(P.start==start and P.d.live.at==start)
now,honor,rp,step=now+60,700,25,140
emit("CURRENCY_DISPLAY_UPDATE")
assert(P.earned==200 and P.earnedRP==40)
honor=400 -- Spending must not erase gains or count again on reload.
emit("CURRENCY_DISPLAY_UPDATE")
now=now+10
login(true)
assert(P.start==start and P.d.live.at==start and #P.d.matches==0)
assert(P.earned==200 and P.earnedRP==40 and P.matchHonor(P.d.live)==200)
-- A disconnect mid-match must retain the original baselines, even if a
-- reward arrives while disconnected and the final callback was skipped.
honor,rp,step=450,50,145
login(false,40,true)
assert(P.start==start and P.d.live.at==start and #P.d.matches==0)
assert(P.earned==250 and P.earnedRP==50 and P.matchHonor(P.d.live)==250)
now=now+10
emit("CURRENCY_DISPLAY_UPDATE")
assert(P.earned==250 and P.earnedRP==50 and P.matchRP(P.d.live)==50)
emit("PVP_MATCH_COMPLETE",1,120)
bg=false
emit("PLAYER_ENTERING_WORLD",false,false)
emit("PLAYER_CAMPING")
emit("LOGOUT_CANCEL")
login(false,60)
assert(P.start==start and P.earned==250 and P.earnedRP==50)
login(true)
assert(P.start==start and P.analytics.summary(1).n==1)
local draw=P.studio.draw
function P.studio.draw(c,v)
    assert(v.sessionHonorHour==5000 and v.sessionRPHour==1000)
    draw(c,v)
end
P.openHome()
P.studio.draw=draw
-- A reset in the same second as a battle ends must keep that battle excluded.
bg=true
emit("PLAYER_ENTERING_WORLD",false,false)
now=now+30
emit("PVP_MATCH_COMPLETE",1,30)
bg=false
emit("PLAYER_ENTERING_WORLD",false,false)
P.startSession()
local reset=now
now=now+30
login(true)
assert(P.start==reset and P.earned==0 and P.analytics.summary(1).n==0)
assert(P.analytics.summary(5).n==2)
emit("PLAYER_CAMPING")
login(false)
assert(not P.start and not P.earned and P.analytics.summary(1).n==0)
login(true)
assert(not P.start and P.analytics.summary(5).n==2)

-- Instant logout, quitting and long breaks all end reconnect eligibility.
for _,name in ipairs({"Logout","Quit"}) do
    P.startSession()
    hooks[name]()
    login(false,5)
    assert(not P.start)
end
P.startSession()
emit("PLAYER_QUITING")
login(false,5)
assert(not P.start)
P.startSession()
login(false,901)
assert(not P.start)
P.startSession()
local original=P.start
login(true,901)
assert(P.start==original)
