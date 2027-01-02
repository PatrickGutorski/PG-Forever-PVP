local _,P=...
local read=P.read

-- Localized spell names match all ranks. Group and single-target versions
-- grant the same coverage, including normal and greater blessings.
local spells={
    {"Fortitude",1243,"Power Word: Fortitude",21562,"Prayer of Fortitude","PRIEST"},
    {"Mark",1126,"Mark of the Wild",21849,"Gift of the Wild","DRUID"},
    {"Intellect",1459,"Arcane Intellect",23028,"Arcane Brilliance","MAGE"},
}
local blessings={
    {"Might",19740,25782},{"Wisdom",19742,25894},{"Kings",20217,25898},
    {"Sanctuary",20911,25899},{"Light",19977,25890},{"Salvation",1038,25895},
}
-- Resolve the default for the logged-in character without writing a class
-- default into the account-wide settings. Explicit on/off choices still win.
function P.buffReminderEnabled()
    if P.cfg.buffReminder~=nil then return P.cfg.buffReminder end
    local class=P.d.classToken or select(2,read(UnitClass,"player"))
    if class=="PALADIN" then return true end
    for _,s in ipairs(spells) do if class==s[6] then return true end end
    return false
end

-- A lookup by spell ID matches just one rank. Include both spell versions
-- and all their ranks before concluding that a player lacks a buff.
local ranks={
    Fortitude={21564,21562,10938,10937,2791,1245,1244,1243},
    Mark={21850,21849,9885,9884,8907,5234,6756,5232,1126},
    Intellect={23028,10157,10156,1461,1460,1459},
    Might={25916,25782,25291,19838,19837,19836,19835,19834,19740},
    Wisdom={25918,25894,25290,19854,19853,19852,19850,19742},
    Kings={25898,20217},Sanctuary={25899,20914,20913,20912,20911},
    Light={25890,19979,19978,19977},Salvation={25895,1038},
}
local function spellKeys()
    local keys={}
    for key,ids in pairs(ranks) do
        for _,id in ipairs(ids) do keys[id]=key end
    end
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

local function secret(value)
    return issecretvalue and issecretvalue(value)
end
local function caster(source)
    if not secret(source) and source and (source=="player" or read(UnitIsUnit,source,"player")) then
        return "player"
    end
    return true
end

-- An unrelated hidden aura shouldn't erase readable buffs on the same unit.
local function scan(unit,keys,buffs)
    local complete=true
    for i=1,80 do
        local name,id,source
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local aura=C_UnitAuras.GetAuraDataByIndex(unit,i,"HELPFUL")
            if secret(aura) then return false end
            if not aura then return complete end
            name,id,source=aura.name,aura.spellId,aura.sourceUnit
        elseif UnitBuff then
            local spell,_,_,_,_,_,owner,_,_,spellId=UnitBuff(unit,i)
            name,source,id=spell,owner,spellId
            if not secret(name) and not name then return complete end
        else return end
        if secret(name) then name=nil end
        if secret(id) then id=nil end
        if not name and not id then complete=false end
        local key=keys[id] or keys[name]
        if key and buffs[key]~="player" then buffs[key]=caster(source) end
    end
end

-- Only query ranks the client makes available. An error, a restricted
-- rank, or an inaccessible result is unknown, never proof of absence.
local function lookup(unit,key,allowed)
    local query=C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID
    if not query then return end
    local complete=true
    for _,id in ipairs(ranks[key]) do
        if allowed[id]==nil then
            local restricted=C_Secrets and C_Secrets.ShouldSpellAuraBeSecret
            allowed[id]=not restricted or read(restricted,id)==false
        end
        if not allowed[id] then
            complete=false
        else
            local ok,aura=pcall(query,unit,id)
            if not ok or secret(aura) or (aura and canaccesstable and not canaccesstable(aura)) then
                complete=false
            elseif aura then return caster(aura.sourceUnit) end
        end
    end
    if complete then return false end
end

local reminderPrefix="Please buff: "
local checkPrefix="Please check buffs: "
function P.isBuffReminder(text)
    return text:find(reminderPrefix,1,true)==1 or text:find(checkPrefix,1,true)==1
        or text:find("Missing buffs (players): ",1,true)==1
end

function P.buffRequest(stam,mark,int,bless)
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

-- Return just the roster fields we need through the same guarded read as UnitClass.
local function raidInfo(index)
    local _,_,_,_,_,class,_,online,dead=GetRaidRosterInfo(index)
    return class,online,dead
end

-- While raid slots load, use this match's friendly scoreboard for provider
-- totals only. It cannot establish a missing aura or supply a cast target.
local function supplementProviders(m,classes,unavailable,knownSize)
    if P.teamMatch~=m or not P.teamRows then return end
    local side=m.faction or m.team or P.team
    local totals,size={},0
    for _,row in ipairs(P.teamRows) do
        if row.side==side then
            size=size+1
            if row.class then totals[row.class]=(totals[row.class] or 0)+1 end
        end
    end
    if size<=knownSize then return end
    for class,n in pairs(totals) do
        local available=n-(unavailable[class] or 0)
        if available>(classes[class] or 0) then classes[class]=available end
    end
end

local function roster(m)
    -- The home party may still be selected while the instance roster loads.
    local category=LE_PARTY_CATEGORY_INSTANCE or (Enum and Enum.PartyCategory and Enum.PartyCategory.Instance)
    local instanceRaid=category and read(IsInRaid,category)
    local raid=instanceRaid or read(IsInRaid)
    local count=read(raid and GetNumGroupMembers or GetNumSubgroupMembers) or 0
    if instanceRaid then count=read(GetNumGroupMembers,category) or count end
    local loading=count<(raid and 2 or 1)
    if ((not raid or loading) and read(UnitExists,"raid1")) or (loading and
        (read(UnitClass,"raid1") or (GetRaidRosterInfo and read(raidInfo,1)))) then
        raid,count=true,40
    elseif loading then
        return nil,"Waiting for battleground group"
    end
    local members,classes,unavailable={},{},{}
    local incomplete=false
    for i=raid and 1 or 0,math.min(count,raid and 40 or 4) do
        local unit=i==0 and "player" or (raid and "raid" or "party")..i
        local _,class=read(UnitClass,unit)
        local online,dead=read(UnitIsConnected,unit),read(UnitIsDeadOrGhost,unit)
        if raid and GetRaidRosterInfo and (not class or online==nil) then
            local token,connected,ghost=read(raidInfo,i)
            class=class or token
            if online==nil then online=connected end
            if dead==nil then dead=ghost end
        end
        -- Provider discovery must not depend on whether we can inspect their buffs.
        if not class or online==nil then
            incomplete=true
        elseif not online or dead then
            unavailable[class]=(unavailable[class] or 0)+1
        else
            classes[class]=(classes[class] or 0)+1
        end
        if online and not dead and read(UnitIsVisible,unit) and (class or read(UnitExists,unit)) then
            members[#members+1]={unit=unit,class=class}
        end
    end
    if not next(members) then return nil,"Waiting for visible teammates" end
    supplementProviders(m,classes,unavailable,incomplete and 0 or (raid and count or count+1))
    return members,classes
end

local function report(m)
    local members,classes=roster(m)
    if not members then return nil,classes end
    local required=math.min(2,classes.PALADIN or 0)
    if not (classes.PRIEST or classes.DRUID or classes.MAGE or required>0) then
        return nil,"No buff providers found"
    end
    local keys,allowed=spellKeys(),{}
    -- Keep roster order stable so the named recipient stays put between ticks.
    local missing={{},{},{},{}}
    local function record(index,member,unknown)
        local list=missing[index]
        if unknown then
            list.unknown=(list.unknown or 0)+1
        else
            list[#list+1]=member
        end
    end
    for _,member in ipairs(members) do
        local unit,class=member.unit,member.class
        local b={}
        member.buffs=b
        local ok,complete=pcall(scan,unit,keys,b)
        local function has(key)
            if b[key] then return b[key] end
            if ok and complete then return false end
            b[key]=lookup(unit,key,allowed)
            return b[key]
        end
        for i,s in ipairs(spells) do
            local eligible=i~=3 or (class~="WARRIOR" and class~="ROGUE")
            if classes[s[6]] and eligible then
                local present=has(s[1])
                if not present then record(i,member,present==nil or (i==3 and not class)) end
            end
        end
        if required>0 then
            local have,unknown=0,0
            for _,s in ipairs(blessings) do
                local present=has(s[1])
                if present then have=have+1 elseif present==nil then unknown=unknown+1 end
                if present=="player" then member.ownBlessing=true end
            end
            if have<required then record(4,member,have+unknown>=required) end
        end
    end
    local text=P.buffRequest(#missing[1],#missing[2],#missing[3],#missing[4])
    local checks={}
    for i,list in ipairs(missing) do
        if list.unknown and #list==0 then checks[#checks+1]=spells[i] and spells[i][1] or "Blessings" end
    end
    if #checks>0 then
        local prompt=checkPrefix..table.concat(checks,", ")
        text=text and (text..". "..prompt) or prompt
    end
    if text then return text,nil,missing end
    return nil,"No buffs missing"
end

function P.buffSeconds(step)
    local seconds=P.cfg.buffSeconds
    -- Zero means the whole preparation phase, including before the first timer.
    if type(seconds)~="number" or seconds<0 or seconds>30 or seconds%5~=0 then seconds=0 end
    return (seconds+(step or 0)*5)%35
end

-- The HUD redraws on each countdown tick and often between ticks. Scan
-- once per second for the prompt, then read the live auras again on click.
local scanned,scannedAt,summary,status,missing
function P.buffReport(m,refresh)
    if not m or not m.waiting or not P.buffReminderEnabled()
        or m.engaged or m.joinedLate or m.gatesOpened or m.estimateExpired
        or m.ended or m.result or m.buffChecked then return end
    local now=time()
    local seconds=P.buffSeconds()
    if m.startsAt and now>=m.startsAt then return end
    if seconds>0 and (not m.startsAt or m.startsAt-now>seconds) then return end
    if not P.buffPreparation(m) then return end
    if refresh or scanned~=m or scannedAt~=now then
        scanned,scannedAt,summary,status,missing=m,now,report(m)
    end
    return summary,status,missing
end

local function spellName(id,fallback)
    return read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id) or fallback
end

local function known(id)
    local check=C_SpellBook and C_SpellBook.IsSpellKnown or IsPlayerSpell or IsSpellKnown
    if not check or not id then return false end
    if read(check,id) then return true end
    -- Some spellbooks expose only the learned rank, not the base ID.
    local name=spellName(id)
    local rank=name and read(C_Spell and C_Spell.GetSpellInfo,name)
    return rank and rank.spellID and rank.spellID~=id and read(check,rank.spellID)
end

-- Use the localized, unranked spell name so the client picks the rank.
-- The secure click has an explicit unit and never changes the player's target.
local function recipient(row,list,blessing)
    for _,member in ipairs(list) do
        local unit,b=member.unit,member.buffs
        if not blessing or (not b[blessing] and not member.ownBlessing) then
            local inRange=read(C_Spell and C_Spell.IsSpellInRange or IsSpellInRange,row.name,unit)
            if inRange~=false and inRange~=0 and read(UnitCanAssist,"player",unit)~=false then
                row.unit,row.guid=unit,read(UnitGUID,unit)
                row.target=read(UnitName,unit) or unit
                return
            end
        end
    end
end

function P.buffRows(missing,choice,preview)
    local rows={}
    local class=select(2,read(UnitClass,"player")) or P.d.classToken
    for i=1,4 do
        local list=missing and missing[i]
        if preview or (list and (#list>0 or list.unknown)) then
            local s=spells[i]
            local row={count=preview and 2*i or #list,unknown=list and list.unknown}
            local id,name,blessing,groupID,groupName
            if s then
                id,name=s[2],s[3]
                if class==s[6] then
                    row.own=known(id)
                    groupID,groupName=s[4],s[5]
                end
            else
                row.blessings=true
                id,name=blessings[1][2],"Paladin blessings"
                if class=="PALADIN" then
                    local options={}
                    for _,option in ipairs(blessings) do
                        if known(option[2]) or known(option[3]) then table.insert(options,option) end
                    end
                    if #options>0 then
                        local option=options[1+(choice or 0)%#options]
                        blessing,id=option[1],option[2]
                        row.own,row.cycle=known(id),#options>1
                        name="Blessing of "..blessing
                        groupID,groupName=option[3],"Greater "..name
                    end
                end
            end
            -- Offer one cast per buff. Check usability by the same unranked
            -- name the secure button casts, including on the pre-click scan.
            if known(groupID) then
                local groupSpell=spellName(groupID,groupName)
                if read(C_Spell and C_Spell.IsSpellUsable or IsUsableSpell,groupSpell)~=false then
                    id,row.name=groupID,groupSpell
                    row.own,row.group=true,true
                end
            end
            row.name=row.name or (s or blessing) and spellName(id,name) or name
            row.icon=read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,id)
                or select(3,read(GetSpellInfo,id))
            if row.own then
                if preview then row.target="Teammate"
                elseif row.count==0 then
                    -- A manual self-cast is safe even when the client cannot
                    -- tell us which teammates need a buff.
                    row.unit,row.target,row.guid="player","self",read(UnitGUID,"player")
                else recipient(row,list,blessing) end
            end
            rows[#rows+1]=row
        end
    end
    return rows
end
