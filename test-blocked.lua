-- Simulate WoW dispatching a protected action failure. Never perform the action.
local db={version=1,characters={},settings={}}
local P,env,now,chat=nil,nil,100,{}
local function loadClient()
    env=setmetatable({ForeverPvPDB=db},{__index=_G})
    env._G=env
    env.loadfile=function(path) return setfenv(assert(loadfile(path)),env) end
    env.print=function(text) chat[#chat+1]=text end
    P=env.loadfile("test.lua")("design-tests")
    env.GetTime=function() return now end
    env.C_AddOns={GetAddOnMetadata=function() return "test-version" end}
end
local function block()
    env.event("ADDON_ACTION_BLOCKED","PGPvPArsenal","PerformEmote()")
end
local function report()
    env.SlashCmdList.FOREVERPVPCONTROL("blocked")
    assert(P.copy:IsShown())
    return P.copy.edit.text
end

loadClient()
env.event("PLAYER_LOGIN")
env.event("ADDON_ACTION_BLOCKED","Other","PerformEmote()")
assert(#db.blockedActions==0 and report():find("No blocked actions"))
P.copy:Hide()
env.event("PLAYER_STARTED_MOVING")
now=now+21
P.minimap.scripts.OnClick(P.minimap,"LeftButton")
env.event("GLOBAL_MOUSE_DOWN","LeftButton")
env.event("UNIT_SPELLCAST_SENT","player","PrivateName","SecretID")
env.InCombatLockdown=function() return true end
env.debugstack=function()
    return [=[[C]: in function 'PerformEmote'
[string "@Interface/AddOns/Blizzard_ChatFrame/Chat.lua"]:88: in function 'PrivateName'
Interface\AddOns\PGPvPArsenal\WorldUI.lua:201: PrivateName
[string "/say PrivateMessage.lua:25"]:1: in main chunk]=]
end
now=now+.25
block()
block()
assert(#chat==1 and chat[1]:find("/pvpa blocked",1,true))
local r=report()
assert(r:find("PerformEmote()  x2",1,true) and r:find("test-version",1,true))
assert(r:find("combat, dashboard home",1,true) and r:find("Minimap dashboard",1,true))
assert(r:find("0.25s ago  UNIT_SPELLCAST_SENT",1,true))
assert(r:find("PGPvPArsenal/WorldUI.lua:201",1,true) and r:find("Blizzard_ChatFrame/Chat.lua:88",1,true))
assert(r:find("C/PerformEmote") and not r:find("Private") and not r:find("SecretID"))
assert(not r:find("PLAYER_STARTED_MOVING"))
now=now+3
env.debugstack=function() error("unavailable") end
block()
assert(#chat==1 and #db.blockedActions==2 and report():find("No stack available"))
now=now+3
env.InCombatLockdown=function() return false end
env.UnitIsDeadOrGhost=function() return true end
env.debugstack=function()
    return [=[[C]: in function 'PerformEmote'
[string "@Interface/AddOns/Blizzard_WorldMap/Blizzard_WorldMap.lua"]:386: in function 'OnShow']=]
end
block()
assert(report():find("out of combat, dead or ghost",1,true))
assert(report():find("Blizzard_WorldMap/Blizzard_WorldMap.lua:386",1,true))
env.event("PLAYER_LOGOUT")
loadClient()
env.event("ADDON_ACTION_FORBIDDEN","PGPvPArsenal","EarlyAction")
env.event("PLAYER_LOGIN")
assert(#db.blockedActions==4 and report():find("EarlyAction")<report():find("PerformEmote"))
for i=1,15 do
    now=now+3
    block()
end
assert(#db.blockedActions==10 and not report():find("EarlyAction"))
