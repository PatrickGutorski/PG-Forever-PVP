-- Simulate independent game locales and check the actual dashboard and tooltip renderers.
local function login(locale,db)
    local env=setmetatable({ForeverPvPDB=db or {version=1,characters={},settings={}}},{__index=_G})
    env._G=env
    env.GetLocale=function() return locale end
    env.loadfile=function(path) return setfenv(assert(loadfile(path)),env) end
    local P=env.loadfile("test.lua")("design-tests")
    local draw=P.studio.draw
    function P.studio.draw(c,v) P.model=v; draw(c,v) end
    env.UnitClass=function() return "Warrior","WARRIOR" end
    env.event("PLAYER_LOGIN")
    env.SlashCmdList.FOREVERPVPCONTROL("settings")
    return P,env
end
local function visible(ui,label)
    for _,text in ipairs(ui.pools.text or {}) do
        if text.visible and text.text==label then return true end
    end
end
local locales={"enUS","enGB","deDE","frFR","esES","esMX","itIT","ptBR","ruRU","koKR","zhCN","zhTW"}
for _,code in ipairs(locales) do
    local P,env=login(code)
    local expected=code=="enGB" and "enUS" or code=="esMX" and "esES" or code
    assert(P.locale==expected and P.cfg.language==nil)
    local translated=expected~="enUS"
    assert((P.L("Settings")~="Settings")==translated,code)
    local ui=P.window.ui
    for i=1,8 do
        P.model.settings(i)
        assert(visible(ui,P.L("Settings")) and visible(ui,P.L("Game language")),code)
        for _,r in ipairs(P.model.options) do
            assert(visible(ui,P.L(r.label)),code.." "..r.label)
            if translated then assert(P.locales[expected][r.label],code.." "..r.label) end
        end
    end
    local lines={}
    local function add(_,text) lines[#lines+1]=text end
    P.UI.tooltip.text({SetText=add,AddLine=add},"Battle Alerts|nMissing buff reminder")
    assert(lines[1]==P.L("Battle Alerts") and lines[2]==P.L("Missing buff reminder"))
    if translated then
        assert(lines[1]~="Battle Alerts" and lines[2]~="Missing buff reminder",code)
        assert(P.L("Battle started")~="Battle started",code)
        assert(P.L("30s start warning")~="30s start warning",code)
        assert(P.L("30s start warning"):find("30",1,true))
        assert(P.L("3 Incoming")~="3 Incoming" and P.L("3 Incoming"):find("3",1,true))
        assert(P.L("Rank 12"):find("12",1,true))
        assert(P.L("Gates in 38s")~="Gates in 38s" and P.L("Gates in 38s"):find("38",1,true))
        assert(P.L("3 Incoming")~=P.L("4 Incoming"))
        assert(P.L("|Hitem:123|h[Attack]|h")=="|Hitem:123|h[Attack]|h")
        assert(P.L("PvP Arsenal")=="PvP Arsenal")
        assert(P.L("|cffff0000Attack|r")=="|cffff0000"..P.L("Attack").."|r")
    end
    local O=P.objectives
    local map=P.L("Arathi Basin")
    assert(O.scene(map)=="Basin")
    assert(O.zoneIndex("Basin",P.L("Blacksmith"))==2)
    local m={map=map,events={},team=1,bars="1240 / 980",duration=812}
    O.preview(m)
    P.d.live=m
    assert(O.report(m,"Farm - 3 incoming","Other"))
    assert(O.estimateReport(m)=="Estimated 07:36 left (Win).",code)
    assert(m.nodes[5].name=="Farm")
    local _,_,selectLanguage=P.languageMenu()
    selectLanguage(2)
    assert(P.cfg.language=="enUS" and P.L("Settings")=="Settings")
    assert(P.L(map)=="Arathi Basin" and O.scene(map)=="Basin")
    selectLanguage(1)
    assert(P.cfg.language==nil and P.locale==expected)
end
local P,client=login("deDE")
-- Exercise both sides of the actual font-clipping check on a recycled label.
local canvas=P.UI.canvas(client.CreateFrame())
local function drawName(width,verbatim)
    canvas:begin()
    local name=canvas:label(0,0,width,18,"Warlock",14,"text",nil,nil,verbatim)
    canvas:finish()
    return name
end
local name=drawName(160)
function name:IsTruncated() return self.width<100 and self.text=="Hexenmeister" end
assert(drawName(60).text=="Hexer")
assert(drawName(160).text=="Hexenmeister")
assert(drawName(60,true).text=="Warlock")
assert(P.L("Warlock")=="Hexenmeister" and P.clientLabel("Warlock")=="Hexenmeister")
assert(P.objectives.scene("Warsongschlucht")=="Pines")
assert(P.objectives.scene("Goulet des Warsong")=="Pines")
local function pick(i)
    for _,button in ipairs(P.window.ui.pools.hits) do
        if button.visible and button.x==676 and button.y==-84 then
            button.action()
            local menu=P.window.filterMenu
            assert(menu:IsShown())
            menu.ui.pools.hits[i].action()
            return
        end
    end
    error("Language dropdown missing")
end
pick(5)
assert(P.cfg.language=="frFR")
local restored=login("deDE",P.db)
assert(restored.locale=="frFR" and restored.L("Settings")=="Paramètres")
assert(restored.objectives.zoneIndex("Basin","Schmiede")==2)
pick(1)
assert(P.locale=="deDE" and not P.cfg.language)
local function placeholders(s)
    local counts={0,0}
    for i in s:gmatch("{([12])}") do counts[tonumber(i)]=counts[tonumber(i)]+1 end
    return table.concat(counts,",")
end
for locale,pack in pairs(P.locales) do
    for key,short in pairs(assert(P.shortLabels[locale])) do
        assert(pack[key] and short~="" and placeholders(key)==placeholders(short),locale.." "..key)
    end
    for key in pairs(P.locales.deDE) do
        assert(pack[key] and pack[key]~="" and placeholders(key)==placeholders(pack[key]),locale.." "..key)
        for number in key:gmatch("%d+") do assert(pack[key]:find(number,1,true),locale.." "..key) end
        for command in key:gmatch("/pvpa %w+") do assert(pack[key]:find(command,1,true)) end
    end
    for key in pairs(pack) do assert(P.locales.deDE[key],locale.." "..key) end
end
local unknown=login("unavailable")
assert(unknown.locale=="enUS")
print("Locale checks passed")
