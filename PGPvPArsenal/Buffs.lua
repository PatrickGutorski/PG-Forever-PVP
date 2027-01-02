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
    local keys,forms={},{}
    for key,ids in pairs(ranks) do
        for _,id in ipairs(ids) do keys[id]=key end
    end
    local function add(key,id,name)
        keys[id],keys[name]=key,key
        local localized=read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id)
        if localized and localized~="" then name=localized; keys[name]=key end
        forms[key]=forms[key] or {}
        table.insert(forms[key],name)
    end
    for _,s in ipairs(spells) do
        add(s[1],s[2],s[3])
        add(s[1],s[4],s[5])
    end
    for _,s in ipairs(blessings) do
        add(s[1],s[2],"Blessing of "..s[1])
        add(s[1],s[3],"Greater Blessing of "..s[1])
    end
    return keys,forms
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
            if not aura then return complete,i==1 end
            name,id,source=aura.name,aura.spellId,aura.sourceUnit
        elseif UnitBuff then
            local spell,_,_,_,_,_,owner,_,_,spellId=UnitBuff(unit,i)
            name,source,id=spell,owner,spellId
            if not secret(name) and not name then return complete,i==1 end
        else return end
        if secret(name) then name=nil end
        if secret(id) then id=nil end
        if not name and not id then complete=false end
        local key=keys[id] or keys[name]
        if key and buffs[key]~="player" then buffs[key]=caster(source) end
    end
end

-- An unavailable query can return nil just like an absent buff. Check access
-- before accepting a negative answer. Cache permissions only for this scan.
local function readable(id,restricted)
    if C_Secrets and C_Secrets.ShouldSpellAuraBeSecret then
        return read(C_Secrets.ShouldSpellAuraBeSecret,id)==false
    end
    if C_Secrets and C_Secrets.GetSpellAuraSecrecy then
        local level=read(C_Secrets.GetSpellAuraSecrecy,id)
        local levels=Enum and Enum.SecrecyLevel
        return level==(levels and levels.NeverSecret or 0)
            or (not restricted and level==(levels and levels.ContextuallySecret or 2))
    end
    return not restricted
end

local function queryAura(query,...)
    local ok,aura=pcall(query,...)
    if not ok or secret(aura) then return end
    if not aura then return false end
    if type(aura)~="table" or (canaccesstable and not canaccesstable(aura)) then return end
    return caster(aura.sourceUnit)
end

local function scanner(stats)
    local keys,forms=spellKeys()
    local allowed,all={},{}
    local byName=C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
    local byID=C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID
    local playerID=C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
    local restricted=C_Secrets and C_Secrets.ShouldAurasBeSecret
        and read(C_Secrets.ShouldAurasBeSecret)~=false
    stats.restricted=not not restricted
    local function lookup(unit,key,complete,empty)
        if all[key]==nil then
            all[key]=true
            for _,id in ipairs(ranks[key]) do
                allowed[id]=readable(id,restricted)
                if not allowed[id] then all[key]=false end
            end
        end
        -- Each localized name covers all ranks of one form. Check both the
        -- single and group spell, including auras applied by another caster.
        local useIDs=byID or (unit=="player" and playerID)
        if byName and all[key] then
            local checked=true
            for _,name in ipairs(forms[key]) do
                local found=queryAura(byName,unit,name,"HELPFUL")
                if found then stats.names=stats.names+1; return found end
                if found==nil then checked=false end
            end
            if checked and (not useIDs or (complete and not empty)) then return false end
        elseif complete and all[key] and (not useIDs or not empty) then
            return false
        end
        local checked=all[key]
        for _,id in ipairs(ranks[key]) do
            if allowed[id] then
                local found
                if unit=="player" and playerID then found=queryAura(playerID,id) end
                if found==nil and byID then found=queryAura(byID,unit,id) end
                if found then stats.ids=stats.ids+1; return found end
                if found==nil then checked=false end
            end
        end
        if checked then return false end
    end
    return function(member)
        local unit=member.unit
        if read(UnitIsUnit,unit,"player") then unit="player" end
        local buffs={}
        member.buffs=buffs
        local ok,complete,empty
        if not restricted then ok,complete,empty=pcall(scan,unit,keys,buffs) end
        if not ok or not complete then stats.partial=stats.partial+1 end
        return function(key)
            if buffs[key] then return buffs[key] end
            buffs[key]=lookup(unit,key,ok and complete,empty)
            return buffs[key]
        end
    end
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

local function roster(m,stats)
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
        loading=false
    end
    local members,classes,unavailable={},{},{}
    local incomplete=false
    for i=raid and 1 or 0,loading and -1 or math.min(count,raid and 40 or 4) do
        local unit=i==0 and "player" or (raid and "raid" or "party")..i
        local _,class=read(UnitClass,unit)
        local online,dead=read(UnitIsConnected,unit),read(UnitIsDeadOrGhost,unit)
        if raid and GetRaidRosterInfo and (not class or online==nil) then
            local token,connected,ghost=read(raidInfo,i)
            class=class or token
            if online==nil then online=connected end
            if dead==nil then dead=ghost end
        end
        if class or read(UnitExists,unit) then stats.roster=stats.roster+1 end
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
    stats.visible=#members
    supplementProviders(m,classes,unavailable,(loading or incomplete) and 0 or (raid and count or count+1))
    if #members==0 then
        -- Class information can arrive before any raid unit becomes visible.
        -- Offer a manual check, without inventing recipients or missing counts.
        local class=select(2,read(UnitClass,"player")) or P.d.classToken
        if class and not classes[class] then classes[class]=1 end
        return members,classes,loading and "Waiting for battleground group" or "Waiting for visible teammates"
    end
    return members,classes
end

local function report(m,stats)
    local members,classes,waiting=roster(m,stats)
    local required=math.min(2,classes.PALADIN or 0)
    if not (classes.PRIEST or classes.DRUID or classes.MAGE or required>0) then
        return nil,waiting or "No buff providers found"
    end
    local inspect=scanner(stats)
    -- Keep roster order stable so the named recipient stays put between ticks.
    local missing={{},{},{},{}}
    if waiting then
        for i,s in ipairs(spells) do
            if classes[s[6]] then missing[i].unknown=true end
        end
        if required>0 then missing[4].unknown=true end
    end
    local function record(index,member,unknown)
        local list=missing[index]
        if unknown then
            list.unknown=(list.unknown or 0)+1
        else
            list[#list+1]=member
        end
    end
    for _,member in ipairs(members) do
        local class=member.class
        local has=inspect(member)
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
    if text then return text,waiting,missing end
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
        local stats={at=now,roster=0,visible=0,partial=0,names=0,ids=0}
        scanned,scannedAt,summary,status,missing=m,now,report(m,stats)
        stats.result=summary or status
        stats.waiting=status and summary and status or nil
        P.d.lastBuffScan=stats
    end
    return summary,status,missing
end

function P.buffDiagnostics()
    local s=P.d.lastBuffScan
    if not s then return {"No pre-battle buff scan recorded for this character."} end
    local mode=s.restricted and "WoW restricts aura lists" or "Aura list scan"
    return {
        date("%Y-%m-%d %H:%M:%S",s.at).."  "..mode,
        ("Roster %d, visible %d, incomplete lists %d"):format(s.roster,s.visible,s.partial),
        ("Buffs found by name %d, by spell ID %d"):format(s.names,s.ids),
        s.result,s.waiting,
    }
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
