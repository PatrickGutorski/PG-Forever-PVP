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
-- Never inspect raid or party tokens. A partially hidden list can still
-- confirm a readable buff, but cannot establish that another is missing.
local function scan(keys,buffs)
    local complete=true
    for i=1,80 do
        local name,id
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local aura=C_UnitAuras.GetAuraDataByIndex("player",i,"HELPFUL")
            if secret(aura) then return false end
            if not aura then return complete end
            name,id=aura.name,aura.spellId
        elseif UnitBuff then
            local spell,_,_,_,_,_,_,_,_,spellId=UnitBuff("player",i)
            name,id=spell,spellId
            if not secret(name) and not name then return complete end
        else return false end
        if secret(name) then name=nil end
        if secret(id) then id=nil end
        if not name and not id then complete=false end
        local key=keys[id] or keys[name]
        if key then buffs[key]=true end
    end
    return false
end

-- An unavailable query can return nil just like an absent buff. Check access
-- before accepting a negative answer.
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
    return true
end

local function scanner(stats)
    local keys,forms=spellKeys()
    local buffs={}
    local api=C_UnitAuras or {}
    local restricted=C_Secrets and C_Secrets.ShouldAurasBeSecret
        and read(C_Secrets.ShouldAurasBeSecret)~=false
    stats.restricted=not not restricted
    local ok,complete
    if not restricted then ok,complete=pcall(scan,keys,buffs) end
    stats.complete=ok and complete or false
    return function(key)
        if buffs[key] then return true end
        local allowed,checked=true,true
        for _,id in ipairs(ranks[key]) do
            if readable(id,restricted) then
                local found
                if api.GetPlayerAuraBySpellID then found=queryAura(api.GetPlayerAuraBySpellID,id) end
                if found==nil and api.GetUnitAuraBySpellID then
                    found=queryAura(api.GetUnitAuraBySpellID,"player",id)
                end
                if found then return true end
                if found==nil then checked=false end
            else
                allowed=false
            end
        end
        -- A hidden rank could be the one we have. Never request it by name.
        if not allowed then return end
        if api.GetAuraDataBySpellName then
            local named=true
            for _,name in ipairs(forms[key]) do
                local found=queryAura(api.GetAuraDataBySpellName,"player",name,"HELPFUL")
                if found then return true end
                if found==nil then named=false end
            end
            if named then return false end
        end
        if checked or stats.complete then return false end
    end
end

local reminderPrefix="Please buff me with "
function P.isBuffReminder(text)
    return text:find(reminderPrefix,1,true)==1 or text:find("Please buff: ",1,true)==1
        or text:find("Please check buffs: ",1,true)==1 or text:find("Missing buffs (players): ",1,true)==1
end

local function report(stats)
    local class=select(2,read(UnitClass,"player")) or P.d.classToken
    local has=scanner(stats)
    local missing,requests,hidden={},{},{}
    local function record(index,name,present)
        if present==false then
            missing[index]=true
            requests[#requests+1]=name
        elseif present==nil then
            hidden[#hidden+1]=name
        end
    end
    for i,s in ipairs(spells) do
        if i~=3 or (class and class~="WARRIOR" and class~="ROGUE") then
            record(i,s[3],has(s[1]))
        end
    end
    -- A single blessing of any kind covers the personal reminder.
    local blessed=false
    for _,s in ipairs(blessings) do
        local present=has(s[1])
        if present then blessed=true; break end
        if present==nil then blessed=nil end
    end
    record(4,"a paladin blessing",blessed)
    if #hidden>0 then stats.hidden=table.concat(hidden,", ") end
    if #requests==0 then
        if stats.hidden then return nil,"WoW is hiding some of your buffs." end
        return nil,"No buffs missing"
    end
    local last=table.remove(requests)
    local list=#requests>0 and (table.concat(requests,", ").." and "..last) or last
    return reminderPrefix..list..".",nil,missing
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
        local stats={at=now,personal=true}
        scanned,scannedAt,summary,status,missing=m,now,report(stats)
        stats.result=summary or status
        P.d.lastBuffScan=stats
    end
    return summary,status,missing
end

function P.buffDiagnostics()
    local s=P.d.lastBuffScan
    if not s or not s.personal then return {"No personal buff scan recorded for this character."} end
    local mode=s.restricted and "WoW restricts aura lists" or s.complete and "Complete aura list" or "Partial aura list"
    return {
        date("%Y-%m-%d %H:%M:%S",s.at).."  "..mode,
        s.result,
        s.hidden and ("Could not verify "..s.hidden) or "All applicable buffs checked.",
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

function P.buffRows(missing,choice,preview)
    local rows={}
    local class=select(2,read(UnitClass,"player")) or P.d.classToken
    for i=1,4 do
        if preview or (missing and missing[i]) then
            local s=spells[i]
            local row={}
            local id,name,blessing,groupID,groupName
            if s then
                id,name=s[2],s[3]
                if class==s[6] then
                    row.own=known(id)
                    groupID,groupName=s[4],s[5]
                end
            else
                id,name=blessings[1][2],"Paladin blessing"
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
            if row.own and not preview then row.unit="player" end
            rows[#rows+1]=row
        end
    end
    return rows
end
