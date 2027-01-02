-- Run from the PvP Arsenal repository root with luajit test-release.lua
-- Only simulated client data is used. No files are modified.
GetBuildInfo=function() return "1.60.1","71619" end
local P=assert(loadfile("test.lua"))("design-tests")
ForeverPvPDB={version=1,characters={},settings={}}
UnitClass=function() return "Warrior","WARRIOR" end
local level=54
UnitLevel=function() return level end
event("PLAYER_LOGIN")
local failures=0
local function check(label,got,want)
    if got~=want then failures=failures+1 end
    print(got==want and "PASS" or "FAIL",label,"actual",tostring(got),"expected",tostring(want))
end
local catalog=P.interface.catalog
local book=catalog.open({transient=true,scope="ranks",unlocked=true})
local G=catalog.logic
for _,r in ipairs({{272698,3,55},{272840,14,60}}) do
    local id,rank,required=unpack(r)
    P.rank=rank
    for _,delta in ipairs({-1,0}) do
        level=required+delta
        check("Level "..level..", unlocked filter, item "..id,#G.filter({book.byID[id]}),delta==0 and 1 or 0)
    end
end
-- Follow the client slot actually queried by the comparison, including ranged gear.
local loc,observed
C_Item.GetItemInfoInstant=function(id) return id,nil,nil,loc end
GetInventoryItemLink=function(_,slot) observed=slot; return "item:100" end
C_Item.GetDetailedItemLevelInfo=function(item) return 60 end
for _,r in ipairs({{"HEAD",1},{"SHOULDER",3},{"CLOAK",15},{"NECK",2},{"CHEST",5},
    {"WRIST",9},{"HAND",10},{"WAIST",6},{"LEGS",7},{"FEET",8},{"RANGED",18},{"RANGEDRIGHT",18},{"THROWN",18},{"WEAPONMAINHAND",16}}) do
    loc,observed="INVTYPE_"..r[1],nil
    local entry={id=100}
    G.filter({entry})
    G.gain(entry)
    check("Inventory slot for "..loc,observed,r[2])
end
-- Main hand and ranged must not share a cached equipped item level.
C_Item.GetItemInfoInstant=function(id) return id,nil,nil,id==200 and "INVTYPE_RANGED" or "INVTYPE_WEAPONMAINHAND" end
GetInventoryItemLink=function(_,slot) return slot end
C_Item.GetDetailedItemLevelInfo=function(item) return item==16 and 70 or item==18 and 40 or 60 end
G.filter({})
check("Main hand is a downgrade",G.gain({id=100}),nil)
check("Ranged is an upgrade",G.gain({id=200}),20)
GetInventoryItemLink=nil
C_Item.GetItemInfoInstant,C_Item.GetDetailedItemLevelInfo=nil,nil
local score={guid="ID",name="Player",faction=1,honorGained=110,killingBlows=8,damageDone=90000,deaths=5,honorableKills=35}
C_PvP.GetScoreInfoByPlayerGuid=function() return score end
C_PvP.GetScoreInfo=function(i) if i==1 then return score end end
local inside=true
GetInstanceInfo=function() return "Warsong Gulch",inside and "pvp" or "none",nil,nil,nil,nil,nil,489 end
local function advance(n) local t=time()+n; time=function(d) return d and os.time(d) or t end end
event("PLAYER_ENTERING_WORLD")
advance(120)
event("PVP_MATCH_COMPLETE",1,120)
inside=false
P.tick()
advance(50)
inside=true
local standing={name="Silverwing Sentinels",reaction=7,currentReactionThreshold=21000,nextReactionThreshold=42000,currentStanding=41990}
C_Reputation={GetFactionDataByID=function(id) if id==890 then return standing end end}
P.tick() -- both score APIs still have the prior result
check("Cached damage on entry",P.d.live.damageDone,nil)
local prior=score
advance(30)
score={guid="ID",name="Player",faction=1,honorGained=20,killingBlows=1,damageDone=3500,deaths=0,honorableKills=3}
C_PvP.GetScoreInfoByPlayerGuid=function() return prior end
event("UPDATE_BATTLEFIELD_SCORE")
check("Fresh roster before personal API",P.d.live.damageDone,3500)
C_PvP.GetScoreInfoByPlayerGuid=function() return score end
C_PvP.GetScoreInfo=function() return prior end
event("UPDATE_BATTLEFIELD_SCORE")
check("Fresh personal API before roster",P.d.live.damageDone,3500)
C_PvP.GetScoreInfo=function() return score end
C_PvP.GetScoreInfoByPlayerGuid=function() return {damageDone=4000,deaths=1} end
standing.reaction,standing.currentStanding,standing.currentReactionThreshold,standing.nextReactionThreshold=8,42000,42000,42999
advance(90)
event("PVP_MATCH_COMPLETE",1,120)
local m=P.d.matches[2]
for _,k in ipairs({"honorGained","killingBlows","damageDone","deaths","honorableKills"}) do
    check("Second match "..k,m[k],score[k])
end
check("Second match analytics HK",P.analytics.summary(5).hk,38)
check("Reputation crossing into Exalted",m.repGained,10)
SlashCmdList.FOREVERPVPCONTROL("export")
check("Corrected counts in CSV",P.copy.edit.text:find(",1,3,0,3500,",1,true)~=nil,true)
score.damageDone=3600
event("UPDATE_BATTLEFIELD_SCORE")
check("Late roster refresh",m.damageDone,3600)
check("Exalted gain remains capped",m.repGained,10)

-- Use a separate database for each migration case. An uncertain match,
-- conflicting payout or ambiguous roster must never trigger a correction.
local function history()
    local function row(damage,honor)
        return {name="Example",classToken="MAGE",faction=0,damageDone=damage,honorGained=honor,
            healingDone=0,honorableKills=5,killingBlows=1,deaths=0}
    end
    local prev,m=row(9000,200),row(9000,200)
    prev.result,prev.ended,prev.rows="Win",100,{row(9000,200)}
    m.result,m.at,m.ended,m.rows="Loss",130,200,{row(1200,50)}
    m.rewards,m.net,m.matchHonor={[1792]=50},50,200
    local d={displayName="Example",matches={prev,m}}
    return {characters={d}},m,prev
end
local A=P.analytics
local db,saved=history()
check("Repair affected matches",A.repairHistory(db),1)
check("Repair damage",saved.damageDone,1200)
check("Repair honor",saved.honorGained,50)
check("Repair cached honor",saved.matchHonor,50)
check("Second pass",A.repairHistory(db),0)
check("Undo affected matches",A.undoRepair(db),1)
check("Undo damage",saved.damageDone,9000)
check("Undo honor",saved.matchHonor,200)
check("Respect undo on login",A.repairHistory(db),0)
for label,change in pairs({
    ["No roster"]=function(m) m.rows=nil end,
    ["No prior roster"]=function(m,p) p.rows=nil end,
    ["Duplicate name"]=function(m) m.rows[2]=m.rows[1] end,
    ["Uncertain class"]=function(m) m.rows[1].classToken="WARRIOR" end,
    ["Wrong faction"]=function(m) m.rows[1].faction=1 end,
    ["Missing field"]=function(m) m.rows[1].deaths=nil end,
    ["Partial match"]=function(m) m.result="Partial" end,
    ["Payout differs"]=function(m) m.rewards[1792]=20 end,
    ["Net differs"]=function(m) m.net=20 end,
    ["No replay"]=function(m) m.damageDone,m.honorGained=1800,50 end,
}) do
    local data,current,priorMatch=history()
    change(current,priorMatch)
    check(label,A.repairHistory(data),0)
end

local R=P.rewards
P.d.gearPrices={[272698]={honor=10,marks=0,build="old"},[20071]={money=55,honor=0,marks=0}}
local cost,stale=R.cost(P.d,book.byID[272698])
check("Replace old-build prices with reference",cost.honor,4500)
check("Mark fallback",stale,true)
check("Unversioned vendor price without reference",R.cost(P.d,book.byID[20071]),nil)
check("No unconfirmed Alliance item",book.byID[271911],nil)
GetMerchantNumItems=function() return 2 end
GetMerchantItemID=function(i) return i==1 and 20071 or 271911 end
C_MerchantFrame={GetItemInfo=function() return {price=135,hasExtendedCost=false} end}
event("MERCHANT_SHOW")
cost,stale=R.cost(P.d,book.byID[20071])
check("Current vendor price",cost.money,135)
check("Vendor observation",cost.observedAt,time())
check("Vendor build",cost.build,"71619")
book=catalog.open()
check("Only confirmed variants appear",book.byID[271911].level,28)
check("Other variants remain hidden",book.byID[271916],nil)
C_Item.GetItemInfo=function() return "Item",nil,nil,60,58 end
check("Client level takes precedence",G.requiredLevel(book.byID[272698]),58)
C_QuestLog={IsOnQuest=function(id) return id==96921 end,
    GetQuestObjectives=function() return {{text="Live objective"}} end}
C_QuestInfoSystem={GetQuestRewardCurrencies=function(id)
    if id==96921 then return {{currencyID=1792,totalRewardAmount=5},{currencyID=3468,totalRewardAmount=123}} end
end}
local q=G.snapshot().quests
check("Quest objective",q[10].title,"Live objective")
check("Read RP from live quest",q[10].reward,"+123 RP")
check("Known quest fallback",q[9].reward,"+1,000 RP")
C_QuestInfoSystem=nil
check("Unknown reward stays unknown",G.snapshot().quests[10].reward,"—")
assert(failures==0,failures.." release checks failed")
