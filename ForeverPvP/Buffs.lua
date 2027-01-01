local _,P=...
local read=P.read

-- Localized spell names match all ranks. Group and single-target versions
-- grant the same coverage, including normal and greater blessings.
local spells={
    {"Fortitude",1243,"Power Word: Fortitude",21562,"Prayer of Fortitude"},
    {"Mark",1126,"Mark of the Wild",21849,"Gift of the Wild"},
    {"Intellect",1459,"Arcane Intellect",23028,"Arcane Brilliance"},
}
local blessings={
    {"Might",19740,25782},{"Wisdom",19742,25894},{"Kings",20217,25898},
    {"Sanctuary",20911,25899},{"Light",19977,25890},{"Salvation",1038,25895},
}
local function spellKeys()
    local keys={}
    local function add(key,id,name)
        keys[id],keys[name]=key,key
        local localized=read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id)
        if localized and localized~="" then keys[localized]=key end
    end
    for _,s in ipairs(spells) do
        add(s[1],s[2],s[3])
        add(s[1],s[4],s[5])
    end
    for _,s in ipairs(blessings) do
        add(s[1],s[2],"Blessing of "..s[1])
        add(s[1],s[3],"Greater Blessing of "..s[1])
    end
    return keys
end

-- Never interpret an inaccessible aura list as a player missing every buff.
local function coverage(unit,keys)
    local buffs={}
    for i=1,80 do
        local name,id
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local aura=C_UnitAuras.GetAuraDataByIndex(unit,i,"HELPFUL")
            if not aura then return buffs end
            name,id=aura.name,aura.spellId
        elseif UnitBuff then
            name=UnitBuff(unit,i)
            if not name then return buffs end
        else return end
        if issecretvalue and (issecretvalue(name) or issecretvalue(id)) then return end
        if not name and not id then return end
        local key=keys[id] or keys[name]
        if key then buffs[key]=true end
    end
end

local reminderPrefix="Please buff: "
function P.isBuffReminder(text)
    return text:find(reminderPrefix,1,true)==1 or text:find("Missing buffs (players): ",1,true)==1
end

local function report()
    local raid=read(IsInRaid)
    local count=read(raid and GetNumGroupMembers or GetNumSubgroupMembers) or 0
    if count<(raid and 2 or 1) then return end
    local members,classes={},{}
    for i=raid and 1 or 0,math.min(count,raid and 40 or 4) do
        local unit=i==0 and "player" or (raid and "raid" or "party")..i
        local _,class=read(UnitClass,unit)
        if class and read(UnitIsConnected,unit) and read(UnitIsVisible,unit)
            and not read(UnitIsDeadOrGhost,unit) then
            members[unit]=class
            classes[class]=(classes[class] or 0)+1
        end
    end
    local required=math.min(2,classes.PALADIN or 0)
    if not (classes.PRIEST or classes.DRUID or classes.MAGE or required>0) then return end
    local keys=spellKeys()
    local stam,mark,int,bless=0,0,0,0
    for unit,class in pairs(members) do
        local ok,b=pcall(coverage,unit,keys)
        if ok and b then
            if classes.PRIEST and not b.Fortitude then stam=stam+1 end
            if classes.DRUID and not b.Mark then mark=mark+1 end
            if classes.MAGE and class~="WARRIOR" and class~="ROGUE" and not b.Intellect then int=int+1 end
            if required>0 then
                local have=0
                for _,s in ipairs(blessings) do if b[s[1]] then have=have+1 end end
                if have<required then bless=bless+1 end
            end
        end
    end
    local missing={}
    local function add(name,n)
        if n>0 then missing[#missing+1]=name.." ("..n..")" end
    end
    add("Fortitude",stam)
    add("Mark",mark)
    add("Intellect",int)
    add("Blessings",bless)
    if #missing>0 then return reminderPrefix..table.concat(missing,", ") end
end

-- Use the same GUID ordering on every client, independent of raid order
-- and realm names. Never persist other players' bids in match history.
local prefix="FPvPBuff1"
local registered,match,peers,round,target,bid
function P.buffSeconds(step)
    local seconds=P.cfg.buffSeconds
    if type(seconds)~="number" or seconds<5 or seconds>30 or seconds%5~=0 then seconds=10 end
    return 5+(seconds-5+(step or 0)*5)%30
end
local function success(result,kind)
    local codes=Enum and Enum[kind]
    return result==true or result==(codes and codes.Success or 0)
end

local function remaining(m)
    if m and m.waiting and m.startsAt and not m.estimatedStart and not m.engaged
        and not m.ended and not m.buffChecked then return m.startsAt-time() end
end

function P.buffMessage(m,tag,message,channel)
    if tag~=prefix or channel~="INSTANCE_CHAT" or type(message)~="string" then return end
    local left=remaining(m)
    if m~=match or not left or left>target+14 or left<=0 then return end
    -- Keep the original wire format for clients using the 10-second default.
    local action,id,seconds=message:match("^([+-])([%w%-]+):(%d+)$")
    if not action then action,id=message:match("^([+-])([%w%-]+)$") end
    if (tonumber(seconds) or 10)~=target then return end
    if id and id~=P.guid then peers[id]=action=="+" or nil end
end

local function announce(action)
    local suffix=target==10 and "" or ":"..target
    local result=read(C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage,
        prefix,action..P.guid..suffix,"INSTANCE_CHAT")
    return success(result,"SendAddonMessageResult")
end

local function anotherSenderHasPriority()
    local raid=read(IsInRaid)
    local count=read(raid and GetNumGroupMembers or GetNumSubgroupMembers) or 0
    for i=1,math.min(count,raid and 40 or 4) do
        local unit=(raid and "raid" or "party")..i
        local id=read(UnitGUID,unit)
        if id and peers[id] and id<P.guid and read(UnitIsConnected,unit) then return true end
    end
    return false
end

local function post(m)
    m.buffChecked=true
    if P.guid and anotherSenderHasPriority() then return end
    local text=report()
    if not text then return end
    local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    local ok,result=pcall(send,text,"INSTANCE_CHAT")
    if not ok or result==false then print("Forever PvP • Could not post in instance chat. "..text) end
end

function P.checkBuffs(m)
    local left=remaining(m)
    if not left or left<=0 then return end
    local seconds=P.buffSeconds()
    local delta=left-seconds
    if match~=m or target~=seconds or delta>14 or not P.cfg.buffReminder then
        if match==m and bid then announce("-") end
        match,peers,round,target,bid=nil,nil,nil,nil,nil
        if delta>14 or not P.cfg.buffReminder or delta<0 then return end
        match,peers,target=m,{},seconds
    end

    -- Coordinate when possible, but a missed bid or unavailable addon
    -- channel must not prevent a reminder from reaching instance chat.
    if P.guid and not registered then
        local result=read(C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix,prefix)
        registered=success(result,"RegisterAddonMessagePrefixResult")
    end
    if delta>0 then
        if registered and P.guid and delta<=10 then
            local phase=delta<=2 and 3 or delta<=4 and 2 or 1
            if phase~=round then
                round=phase
                if phase<3 or not anotherSenderHasPriority() then bid=announce("+") or bid end
            end
        end
        return
    end
    -- Only catch up if this client was already tracking the countdown.
    if delta < -2 then return end
    if not bid then
        -- Stagger uncoordinated clients so the first instance-chat echo
        -- can cancel the others before they send.
        if round=="pending" then return end
        round="pending"
        C_Timer.After(math.random() * 1.5,function()
            local remainingTime=remaining(m)
            if match==m and round=="pending" and P.cfg.buffReminder and P.buffSeconds()==seconds
                and remainingTime and remainingTime>0 and remainingTime<=seconds
                and (not P.d or P.d.live==m) then post(m) end
        end)
    else post(m) end
end
