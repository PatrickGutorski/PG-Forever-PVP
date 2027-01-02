-- Simulate independent addon clients. Only the notice version survives reload.
local prefix="PGPvPArsenal"
local function client(version,db)
    local c={now=100,sent={},notices={},timers={},db=db or {},events={}}
    local env=setmetatable({},{__index=_G})
    local P={db=c.db}
    env._G=env
    env.CreateFrame=function()
        return {
            RegisterEvent=function(_,name) c.events[name]=true end,
            SetScript=function(_,name,fn) assert(name=="OnEvent"); c.event=fn end,
        }
    end
    env.C_AddOns={GetAddOnMetadata=function(name,key)
        if name==prefix and key=="Version" then return version end
    end}
    env.UnitName=function() return "Player" end
    env.GetRealmName=function() return "My Realm" end
    env.IsInGroup=function(id) return id==1 and c.home~=nil or id==2 and c.bg==true end
    env.IsInRaid=function() return c.home=="RAID" end
    env.IsInGuild=function() return c.guild end
    env.InCombatLockdown=function() return c.combat end
    env.GetTime=function() return c.now end
    env.issecretvalue=function(x) return x==c end
    env.C_Timer={After=function(delay,fn) table.insert(c.timers,{at=c.now+delay,fn=fn}) end}
    env.C_ChatInfo={
        RegisterAddonMessagePrefix=function(name) return name==prefix and 0 or 2 end,
        InChatMessagingLockdown=function() return c.locked or false end,
        AreOutgoingAddonChatMessagesRestricted=function() return c.restricted or false end,
        SendAddonMessage=function(name,text,channel)
            table.insert(c.sent,{name,text,channel})
            return 0
        end,
    }
    env.print=function(text) table.insert(c.notices,text) end
    for _,file in ipairs({"Engine","Locale","VersionCheck"}) do
        setfenv(assert(loadfile(prefix.."/"..file..".lua")),env)(prefix,P)
    end
    P.startVersionCheck()
    function c:fire(event,...)
        assert(self.events[event],event)
        self.event(nil,event,...)
    end
    function c:flush(seconds)
        self.now=self.now+(seconds or 3)
        local timers=self.timers
        self.timers={}
        for _,t in ipairs(timers) do
            if t.at<=self.now then t.fn() else table.insert(self.timers,t) end
        end
    end
    function c:receive(who,msg,channel,name)
        self:fire("CHAT_MSG_ADDON",name or prefix,msg,channel or "PARTY",who)
    end
    return c
end

local a=client("0.3.9")
a.home="PARTY"
for _=1,10 do a:fire("GROUP_ROSTER_UPDATE") end
a:flush()
assert(#a.sent==1 and table.concat(a.sent[1],"/")==prefix.."/Q:0.3.9/PARTY")
local b=client("0.3.10")
b.home="PARTY"
b:fire("PLAYER_ENTERING_WORLD")
b:flush()
for _=1,10 do b:receive("Older",a.sent[1][2]) end
b:flush()
assert(#b.sent==2 and b.sent[2][2]=="V:0.3.10")
b:receive("Older",a.sent[1][2])
b:flush()
assert(#b.sent==2 and #b.notices==0)
b:receive("Another",a.sent[1][2])
b:flush(12)
assert(#b.sent==3 and b.sent[3][2]=="V:0.3.10")
a:receive("Alice",b.sent[1][2])
a:receive("Alice-MyRealm",b.sent[2][2])
a:receive("Player-MyRealm","Q:0.3.10")
a:receive("Bob","Q:0.3.11")
a:receive("Bob","Q:0.3.10","WHISPER")
a:receive("Bob","Q:0.3.10","PARTY","Other")
a:receive("Bob","Q:0.3.10","GUILD")
a:receive("Bob",a)
a:receive(a,"Q:0.3.10")
for _,bad in ipairs({"Q:0.3.10-beta","V:0.3.010","V:0.3.10|r","X:0.3.10","Q:9.9.99999","V:0.3.8"}) do
    a:receive("One",bad)
    a:receive("Two",bad)
end
a:flush()
assert(#a.notices==0 and #a.sent==1 and not a.db.lastUpdateNotice)
a.guild=true
a:fire("PLAYER_GUILD_UPDATE")
a:flush()
assert(#a.sent==2 and a.sent[2][3]=="GUILD")
a:receive("Carol",b.sent[2][2],"GUILD")
assert(#a.notices==1 and a.db.lastUpdateNotice=="0.3.10")
assert(a.notices[1]:find("0.3.10",1,true) and a.notices[1]:find("0.3.9",1,true))
a:receive("Dan","Q:0.3.10")
assert(#a.notices==1)
for key in pairs(a.db) do assert(key=="lastUpdateNotice") end
local r=client("0.3.9",a.db)
r.home,r.bg,r.combat="RAID",true,true
r:fire("GROUP_ROSTER_UPDATE")
r:flush()
assert(#r.sent==0)
r.combat,r.locked=false,true
r:fire("PLAYER_REGEN_ENABLED")
r:flush()
assert(#r.sent==0)
r.locked,r.restricted=false,true
r:fire("PLAYER_ENTERING_WORLD")
r:flush()
assert(#r.sent==0)
r.restricted=false
r:fire("GROUP_ROSTER_UPDATE")
r:flush()
assert(#r.sent==2 and r.sent[1][3]~=r.sent[2][3])
for _,msg in ipairs(r.sent) do assert(msg[3]=="RAID" or msg[3]=="INSTANCE_CHAT") end
for _,name in ipairs({"One","Two"}) do r:receive(name,"V:0.3.10","RAID") end
assert(#r.notices==0)
r:receive("One","V:0.4.0","RAID")
r:receive("Two","Q:0.4.0","INSTANCE_CHAT")
assert(#r.notices==1 and r.db.lastUpdateNotice=="0.4.0")
r.bg=false
r:fire("GROUP_ROSTER_UPDATE")
r.bg=true
r:fire("GROUP_ROSTER_UPDATE")
r:flush()
assert(#r.sent==3 and r.sent[3][3]=="INSTANCE_CHAT")
