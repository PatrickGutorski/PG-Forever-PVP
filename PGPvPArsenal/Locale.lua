local _,P=...
-- Keep model keys, records, spell names and outgoing messages in their original
-- form. Only the text drawn by PvP Arsenal passes through this module.
P.locales={}
P.shortLabels={}
local languages={
    {"auto","Game language"},{"enUS","English"},{"deDE","Deutsch"},{"esES","Español"},
    {"frFR","Français"},{"itIT","Italiano"},{"ptBR","Português"},{"ruRU","Русский"},
    {"koKR","한국어"},{"zhCN","简体中文"},{"zhTW","繁體中文"},
}
local aliases={enGB="enUS",esMX="esES",ptPT="ptBR"}
local game=GetLocale and GetLocale() or "enUS"
P.gameLocale=aliases[game] or game
local dict,cache,cacheCount
local mapNames={"Arathi Basin","Warsong Gulch","Alterac Valley","Darkspear Islands"}
-- Classic and later clients use different names for Warsong Gulch.
local mapKeys={Warsongschlucht="Warsong Gulch",["Goulet des Warsong"]="Warsong Gulch"}
local mapsLoaded=false
function P.mapKey(name)
    if not mapsLoaded then
        mapsLoaded=true
        for _,translations in pairs(P.locales) do
            for _,key in ipairs(mapNames) do
                local label=translations[key]
                if label then mapKeys[label:gsub("’","'")]=key end
            end
        end
    end
    return mapKeys[name] or (name:find("’",1,true) and mapKeys[name:gsub("’","'")]) or name
end
-- Input matching always follows the actual client, independently of the UI override.
function P.clientLabel(key)
    local pack=P.locales[P.gameLocale]
    return pack and pack[key] or key
end
function P.useLanguage(choice)
    local locale=choice and choice~="auto" and choice or P.gameLocale
    locale=aliases[locale] or locale
    if not P.locales[locale] then locale="enUS" end
    P.locale=locale
    dict,cache,cacheCount=P.locales[locale],{},0
end
function P.languageMenu()
    local names,selected={},1
    for i,entry in ipairs(languages) do
        names[i]=entry[2]
        if P.cfg.language==entry[1] then selected=i end
    end
    return names,selected,function(i)
        local entry=languages[i]
        if not entry then return end
        P.cfg.language=i~=1 and entry[1] or nil
        P.useLanguage(P.cfg.language)
        P.refresh()
        P.render()
    end
end

local function insert(text,a,b)
    return (text:gsub("{([12])}",function(i) return i=="1" and a or b end))
end
function P.phrase(key,a,b)
    return insert(dict and dict[key] or key,a,b)
end

-- Numeric placeholders preserve the exact formatted value and its WoW color.
-- A whole sentence is translated before considering separate dashboard fields.
local function numeric(s)
    local values,parts,at={},{},1
    for i=1,2 do
        local a,b=s:find("%d[%d,.:–]*[%+%%]?",at)
        local first,last=s:find("|c%x%x%x%x%x%x%x%x.-|r",at)
        if first and (not a or first<a) then a,b=first,last end
        if not a then break end
        values[i]=s:sub(a,b)
        parts[i]=s:sub(at,a-1).."{"..i.."}"
        at=b+1
    end
    local key=table.concat(parts)..s:sub(at)
    if dict[key] then return insert(dict[key],values[1],values[2]) end
end
local function part(s)
    if dict[s] then return dict[s] end
    if not s:find("%a") then return s end
    local color,value=s:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r$")
    if color and not value:find("|r",1,true) then return color..part(value).."|r" end
    local icon,caption=s:match("^(|T.-|t )(.+)$")
    if icon then return icon..part(caption) end
    local menu,sub=s:match("^(.-) → (.+)$")
    if menu then return part(menu).." → "..part(sub) end
    local stem=s:match("^(.-) rep$")
    if stem and dict[stem] then return P.phrase("{1} rep",dict[stem]) end
    local map=s:match("^(.-) marks$")
    if map and dict[map] then return P.phrase("{1} marks",dict[map]) end
    local command,target=s:match("^(%a+) (.+)$")
    if (command=="Expand" or command=="Collapse") and dict[command.." {1}"] then
        return P.phrase(command.." {1}",part(target))
    end
    local a=s:match("^(.-) after combat$")
    if a and dict[a] then return P.phrase("{1} after combat",dict[a]) end
    local selectView=s:match("^Click to select (.+)$")
    if selectView then return P.phrase("Click to select {1}",part(selectView)) end
    local owner=s:match("^Taken by (.+)$")
    if owner then return P.phrase("Taken by {1}",part(owner)) end
    local who,route=s:match("^(E?FC) (.+)$")
    if who then
        return who.." "..route:gsub("%a+",function(word)
            return dict[word] or dict[word:gsub("^%l",string.upper)] or word
        end)
    end
    local flags=s:match("^(%d+) of 3 flags captured$")
    if flags then return P.phrase("{1} of 3 flags captured",flags) end
    if s:sub(1,1)=="+" and s:sub(2,2):match("%d") and s:sub(-4)==" rep" then
        return P.phrase("{1} rep",s:sub(1,-5))
    end
    if s:find("%d") then
        local translated=numeric(s)
        if translated then return translated end
    end
    local label,status=s:match("^(.-) %(([^()]+)%)$")
    if label then return part(label).." ("..part(status)..")" end
    local left,right=s:match("^(.-) / (.+)$")
    if left then return part(left).." / "..part(right) end
    local lead,word,tail=s:match("^(%s*)(.-)(%s*)$")
    if word~=s then return lead..part(word)..tail end
    local prefix,rest=s:match("^(%d[%d,.:]*%+?%s+)(.+)$")
    if prefix then return prefix..(dict[rest] or dict[rest:gsub("^%l",string.upper)] or rest) end
    local name,num=s:match("^(.-)(%s+[%d%+%-~][%d%.:%+%%,hms /–%-]*)$")
    if name and dict[name] then return dict[name]..num end
    return s
end

local fonts={koKR="Fonts\\2002.TTF",zhCN="Fonts\\ARKai_T.TTF",zhTW="Fonts\\blei00d.TTF",ruRU="Fonts\\FRIZQT___CYR.TTF"}
function P.font(text)
    if type(text)=="string" and not (issecretvalue and issecretvalue(text)) then
        if text:find("[\234-\237][\128-\191][\128-\191]") then return fonts.koKR end
        if text:find("[\228-\233][\128-\191][\128-\191]") then
            return (P.locale=="zhTW" or text=="繁體中文") and fonts.zhTW or fonts.zhCN
        end
        if text:find("[\208-\211][\128-\191]") then return fonts.ruRU end
        if text:find("~",1,true) then return "Fonts\\ARIALN.TTF" end
    end
    return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end

function P.L(text)
    if (issecretvalue and issecretvalue(text)) or type(text)~="string" then return text end
    if P.gameLocale~="enUS" then text=P.mapKey(text) end
    if not dict then return text end
    if dict[text] then return dict[text] end
    if cache[text] then return cache[text] end
    if not text:find("%a") or text:find("|H",1,true) then return text end
    local result
    if text:find(" • ",1,true) or text:find("  ",1,true) then
        result=text:gsub(" +• +","\001%0\001"):gsub("  +","\001%0\001")
        result=result:gsub("[^\001]+",function(s) return s:find("%a") and part(s) or s end):gsub("\001","")
    else result=part(text) end
    if cacheCount>=512 then cache,cacheCount={},0 end
    cache[text]=result
    cacheCount=cacheCount+1
    return result
end
