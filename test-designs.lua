-- luajit test-designs.lua [StudioDark]
local P=assert(loadfile("test.lua"))("design-tests")
-- Verify actual media references even when a design bypasses the common art helper.
local checked={}
-- Render the actual hover strings from every page. Formatting separators must
-- be consumed by the tooltip renderer, never shown to the player.
local rendered={}
local function checkLine(_,text)
    assert(type(text)=="string" and not text:find("[\n\t]") and not text:find("|n",1,true),text)
end
local tipMock={SetText=checkLine,AddLine=checkLine,AddDoubleLine=function(self,left,right)
    checkLine(self,left)
    checkLine(self,right)
end}
local finish=P.UI.finish
function P.UI:finish()
    finish(self)
    local hits=self.pools.hits or {}
    for i=1,hits.used or 0 do
        local tip=hits[i].tip
        if type(tip)=="string" and not rendered[tip] then
            P.UI.tooltip.text(tipMock,tip,hits[i].action)
            rendered[tip]=true
        end
    end
    local textures=self.pools.tex or {}
    for i=1,textures.used or 0 do
        local path=textures[i].texturePath
        if type(path)=="string" and not checked[path] then
            local file=path:gsub("\\","/"):match("^Interface/AddOns/(.+%.tga)$")
            if file then assert(io.open(file,"rb")):close() end
            checked[path]=true
        end
    end
end
local cmd=SlashCmdList.FOREVERPVPCONTROL
local specific=...
assert(not specific or specific=="StudioDark")
local model,editor,teams
do
    local design=assert(P.studio)
    local draw,roster,placement=design.draw,design.teams,design.editor
    function design.teams(c,v) teams=v; roster(c,v) end
    function design.editor(c,v) editor=v; placement(c,v) end
    function design.draw(c,v) model=v; draw(c,v) end
end
local character={matches={},favorites={}}
local alt={displayName="Offline",team=0,matches={},favorites={},rank=14}
ForeverPvPDB=specific and {version=1,characters={["Player-Realm"]=character,Alt=alt},settings={design="original"}} or {version=1,characters={},settings={}}
local tickers=0
C_Timer.NewTicker=function(delay,fn) if fn==P.tick then tickers=tickers+1 end end
UnitRace=function() return "Night Elf","NightElf",4 end
UnitSex=function() return 3 end
event("PLAYER_LOGIN")
if not specific then
    character=P.d
    P.db.characters.Alt=alt
end
assert(tickers==1 and P.d==character)
for _,f in ipairs(P.layout.frames) do
    function f:GetWidth() return self.width end
    function f:GetHeight() return self.height end
end
assert(P.cfg.design==nil and not P.selectDesign and not P.designs)
local function home()
    P.openHome()
    assert(model.page=="home" and P.window:IsShown())
end
local maps={"Alterac Valley","Arathi Basin","Warsong Gulch","Darkspear Islands"}
local function fixture()
    for i=1,23 do
        local m={ended=time()-(23-i)*1800,map=maps[1+(i-1)%4],duration=650+i*35,wait=i*11,
            result=i%3==0 and "Loss" or "Win",events={{at=time()-10,text="Flag returned"}},killingBlows=i,honorableKills=10+i,
            deaths=i%5,damageDone=i*5512,healingDone=i*337,honorGained=i*80,rp=i*25,repGained=i*12,
            rows={{name="Player",faction=1,healingDone=2311},{name="Rival",faction=0,damageDone=8888}},
            objectives={Captures=3},gear={[1]=123,[12]=124},items={{id=20560,count=1}}}
        character.matches[i]=m
    end
    character.encounters={{name="Rogue Example",guid="B",class="ROGUE",level=60,zone="Tanaris",at=time()-10,result="Victory"}}
    character.classToken="MAGE"
    P.rank,P.step,P.threshold,P.week,P.cap=8,4250,7200,3850,18000
    P.d.honor,P.d.rp=9730,1750
    P.analytics.changed(character.matches[23])
end
local function explore()
    home()
    for _,page in ipairs({"maps","history","gear","quests","world","settings","characters","records"}) do
        model.go(page)
        assert(model.page==page)
        assert(P.world.search:IsShown()==(page=="history" or page=="world"))
        if page=="settings" then
            model.settings(8)
            for _,option in ipairs(model.options) do assert(option.label~="Interface") end
            for _,name in ipairs({"Edit Battle HUD","Edit Battle alerts","Edit Threat tracker"}) do
                local labels=P.window.ui.pools.text
                for i=1,labels.used do assert(labels[i].text~=name) end
            end
            P.interface.scroll(-1)
            P.interface.scroll(1)
        end
    end
    home()
end
local function hitAt(x,y,window)
    local hits=(window or P.window).ui.pools.hits
    local target
    for i=1,hits.used do
        local h=hits[i]
        if x>=h.x and x<h.x+h.width and y>=-h.y and y<h.height-h.y then
            assert(not target,"Ambiguous click target")
            target=h
        end
    end
    return target
end
local function click(x,y,button)
    local target=hitAt(x,y)
    assert(target and target.action,"No action at "..x..","..y)
    target.scripts.OnClick(target,button or "LeftButton")
end
local function selectFilter(name,current,window)
    local menu=(window or P.window).filterMenu
    assert(menu:IsShown())
    local labels,hits=menu.ui.pools.text,menu.ui.pools.hits
    assert(labels.used==hits.used)
    local option,checked
    local textures=menu.ui.pools.tex
    for i=1,textures.used do
        local t=textures[i]
        if t.texturePath:match("Check%.tga$") then
            assert(not checked)
            checked=t
        end
    end
    assert(checked)
    for i=1,labels.used do
        local label=labels[i]
        if label.text==name then option=hits[i] end
        local h=hits[i]
        local marked=checked.x>=h.x and checked.x<h.x+h.width and checked.y<=h.y and checked.y>h.y-h.height
        assert(marked==(label.text==current))
        assert(label.rgb==P.UI.palette[marked and "violet" or "sub"]:lower())
    end
    assert(option,name)
    option.scripts.OnClick(option,"LeftButton")
    assert(not menu:IsShown())
end
local function inspectMatch()
    click(325,285) -- Latest report
    assert(model.m==character.matches[23])
    model.back()
    click(1172,607) -- Open library
    click(606,246) -- Second row
    assert(model.m==character.matches[22])
    assert(model.page=="match" and #model.timeline==1 and #model.loadout==2)
    model.back()
    assert(model.page=="history")
    home()
end
local function labelFor(text,minX,minY)
    local labels=P.window.ui.pools.text
    for i=1,labels.used do
        if labels[i].text==text and (not minX or labels[i].x>=minX) and (not minY or -labels[i].y>=minY) then return labels[i] end
    end
    error("Missing label "..text)
end

local function checkSideCard(title)
    local label=labelFor(title,998)
    assert(label.font==18 and label.rgb==P.UI.palette.sky:lower())
end

local function navLabel(title)
    local labels=P.window.ui.pools.text
    for i=1,labels.used do
        local l=labels[i]
        if l.x==51 and l.text==title then return l end
    end
    error("Missing sidebar link "..title)
end
local function checkNavCount(title,n)
    local link=navLabel(title)
    local labels=P.window.ui.pools.text
    for i=1,labels.used do
        local count=labels[i]
        if count.x==137 and count.y==link.y then
            assert(n~=nil and count.text==model.digits(n),title.." counter: "..count.text)
            local tint=title=="Wishlist" and P.UI.statColors.honorGained or P.UI.statColors.games
            assert(count.font==14 and count.align=="RIGHT" and count.rgb==(n>0 and tint or P.UI.palette.dim:lower()))
            return
        end
    end
    assert(n==nil,"Missing counter for "..title)
end
local function checkSelectedLink(title,color)
    local label=navLabel(title)
    assert(label.rgb==P.UI.palette.text:lower())
    local tex=P.window.ui.pools.tex
    for i=1,tex.used do
        local t=tex[i]
        if t.x==11 and t.y==label.y-8 and t.width==3 then
            assert(t.tint==color)
            return
        end
    end
    error("Missing selection marker for "..title)
end
local function clickNav(title)
    local label=navLabel(title)
    click(label.x+8,-label.y+label.height/2)
end

local function checkLiveUpdates(m)
    local direct,indexed,secret=C_PvP.GetScoreInfoByPlayerGuid,C_PvP.GetScoreInfo,issecretvalue
    local getCurrency=C_CurrencyInfo.GetCurrencyInfo
    local row={guid="ID",faction=1,killingBlows=3,honorableKills=17,damageDone=8341,healingDone=0}
    C_PvP.GetScoreInfoByPlayerGuid=function() return row end
    C_PvP.GetScoreInfo=function() return row end
    m.at,m.startedAt,m.engaged=time()-720,time()-720,true
    local oldHonor,oldRP=P.d.honor,P.d.rp
    local oldCurrencyGain=P.currencyGain
    m.gainSession,m.startEarned,m.startGain=P.start,P.earned,P.earnedRP
    m.events={{at=time()-90,text="Old event"},{at=time()-70,text="Mine assaulted"},
        {at=time()-60,text="Farm assaulted"},{at=time()-30,text="Stables assaulted"},{at=time()-25,text="Farm captured"},
        {at=time()-15,text="Mine captured"},{at=time()-10,text="Stables defended"}}
    event("UPDATE_BATTLEFIELD_SCORE")
    labelFor("8,341")
    labelFor("11:50")
    assert(#model.context.events==6 and model.context.events[6].text=="Mine assaulted")
    local last=labelFor("Mine assaulted")
    assert(-last.y+last.height==737)
    assert(not pcall(labelFor,"Old event"))
    assert(labelFor("Stables defended").y>labelFor("Farm captured").y)
    assert(model.context.stats[5].value=="0" and model.context.rp==0)
    -- Same clock tick, but a new score. Simulate a numeric display-only
    -- field. Only a text region may receive it, never the saved match.
    issecretvalue=function(x) return x==98765 or secret(x) end
    row.damageDone,row.honorableKills=98765,21
    event("UPDATE_BATTLEFIELD_SCORE")
    assert(model.context.stats[2].value=="21" and m.damageDone==8341)
    local scores=P.window.ui.pools.liveScores
    local damage
    for i=1,scores.used do
        if scores[i].text=="98765" then damage=scores[i] end
    end
    assert(damage and damage.visible and damage.font==19)
    local refused={SetFormattedText=function() error("display restricted") end}
    assert(model.context.stats[4].paint(refused)==false)
    -- A region that has displayed a restricted score must never be measured
    -- or handed to a later page. Exercise the transition with the match active.
    model.go("quests")
    assert(not damage.visible and scores.used==0 and not model.context.stats)
    labelFor("Week 10")
    clickNav("Battlegrounds")
    assert(model.page=="maps" and not model.focus)
    event("UPDATE_BATTLEFIELD_SCORE")
    labelFor("Compare battlegrounds")
    assert(not damage.visible and scores.used==0)
    for _,scope in ipairs({"ranks","favorites"}) do
        home()
        model.rewards(scope)
        assert(not damage.visible and scores.used==0)
        labelFor("Battlegrounds")
        click(300,42-labelFor("Class & specialization",208).y)
        event("UPDATE_BATTLEFIELD_SCORE")
        selectFilter("Priest","Mage")
        assert(model.filters[1].options[model.filters[1].selected]=="Priest")
        click(1190,99)
    end
    home()
    model.history()
    labelFor("All battlegrounds")
    explore()
    P.refresh()
    assert(damage.visible and damage.text=="98765")
    row.damageDone=17777
    event("UPDATE_BATTLEFIELD_SCORE")
    assert(m.damageDone==17777 and not model.context.stats[4].paint)
    labelFor("17,777")
    event("PLAYER_DEAD")
    assert(model.context.stats[3].value=="3")
    C_CurrencyInfo.GetCurrencyInfo=function(id)
        return {quantity=getCurrency(id).quantity+(id==1792 and 27 or id==3468 and 13 or 0)}
    end
    event("CURRENCY_DISPLAY_UPDATE")
    assert(model.context.honor==27 and model.context.rp==13 and m.rp==nil)
    C_CurrencyInfo.GetCurrencyInfo=getCurrency
    C_PvP.GetScoreInfoByPlayerGuid,C_PvP.GetScoreInfo,issecretvalue=direct,indexed,secret
    event("CURRENCY_DISPLAY_UPDATE")
    P.earned,P.earnedRP,P.currencyGain=m.startEarned,m.startGain,oldCurrencyGain
    P.d.honor,P.d.rp=oldHonor,oldRP
    P.teamMatch,P.teamRows=nil,nil
end

local function checkLive(live,scene)
    -- The prior battleground's scoreboard must not leak into a new match.
    local title=labelFor("Killing blows")
    assert(labelFor("Team composition").rgb==P.UI.palette.sky:lower())
    assert(title.rgb==P.UI.palette.sub:lower() and title.font==13 and -title.y>192 and -title.y+title.height < -labelFor("Team composition").y)
    assert(not pcall(labelFor,"Rank points") and labelFor("Honor kills").y==title.y)
    assert(labelFor("Honor",1100).y==title.y)
    assert(not hitAt(300,240) and not hitAt(1200,240))
    local icons=P.window.ui.pools.tex
    local count=0
    for i=1,icons.used do
        local t=icons[i]
        if -t.y>248 and -t.y<254 and t.x>236 then
            count=count+1
            local field=model.context.stats[count]
            local key=field and field.key or "honorGained"
            assert(t.texturePath:find(P.UI.statIcons[key]..".tga",1,true))
        end
    end
    assert(count==6)
    labelFor("Warrior")
    local empty=model.context.composition
    assert(empty.sides[1].total==0 and empty.classes[3].left=="—")
    P.teamMatch,P.teamRows=live,{
        {name="One",side=1,class="MAGE",rank=7},
        {name="Two",side=1,class="MAGE",rank=10},
        {name="Three",side=0,class="PRIEST",rank=6},
        {name="Four",side=0},
    }
    P.refresh()
    local t=model.context.composition
    assert(t.sides[1].total==2 and t.sides[1].average=="8.5" and t.sides[2].average=="6.0")
    assert(t.peak==2 and t.classes[3].left==2 and t.classes[3].right=="—")
    assert(t.classes[5].left==0 and t.classes[5].right==1)
    local avg,other=labelFor("8.5",940),labelFor("6.0",940)
    assert(avg.font==17 and other.font==avg.font and other.y==avg.y)
    assert(avg.rgb==P.UI.palette.blue:lower() and other.rgb==P.UI.palette.red:lower())
    assert(t.sides[2].rankCount==1)
    local bars={}
    for i=1,icons.used do
        local bar=icons[i]
        if bar.x>940 and -bar.y>427 and bar.height==6 then bars[bar.tint]=bar end
    end
    local blue,red=bars[P.UI.palette.blue:lower()],bars[P.UI.palette.red:lower()]
    assert(blue.x+blue.width<red.x and math.abs(blue.width-2*red.width)<=1)
    -- Frames sharing a stratum can interleave the dashboard and roster draw layers.
    local function checkRosterLayer()
        assert(P.window:IsShown() and P.teams:IsShown())
        assert(P.window.strata=="DIALOG" and P.teams.strata=="FULLSCREEN",
            "Team composition must render above the dashboard")
    end
    local mage=labelFor("Mage",940)
    click(mage.x+10,10-mage.y)
    checkRosterLayer()
    assert(P.teams:IsShown() and not teams.compact and teams.classes[3].selected)
    assert(teams.sides[1].rows[1].name=="Two" and #teams.sides[2].rows==0)
    local function checkRanks(size)
        local labels=P.teams.ui.pools.text
        local averages,counts={},{}
        for i=1,labels.used do
            local l=labels[i]
            if l.text=="8.5" or l.text=="6.0" then
                assert(l.font==size)
                averages[#averages+1]=l
            elseif l.text=="2" and -l.y<124 then
                assert(l.font==size)
                counts[#counts+1]=l.x+l.width/2
            end
        end
        assert(#averages==2 and #counts==2)
        assert(counts[1]<teams.w*.2 and counts[2]>teams.w*.8)
        assert(averages[1].x+averages[1].width+averages[2].x==teams.w)
        local textures=P.teams.ui.pools.tex
        local badges={}
        for i=1,textures.used do
            local t=textures[i]
            if t.texturePath:match("AverageRank%.tga$") then badges[t.tint]=t end
        end
        local hits=P.teams.ui.pools.hits
        for i,side in ipairs(teams.sides) do
            local badge=badges[P.UI.palette[side.tint]:lower()]
            assert(badge and averages[i].rgb==badge.tint)
            local hover
            for j=1,hits.used do
                local hit=hits[j]
                if type(hit.tip)=="string" and hit.tip:find(side.label.." average PvP rank",1,true) then hover=hit end
            end
            assert(hover and hover.tip:find(side.rankCount.." of 2",1,true))
            for _,part in ipairs({badge,averages[i]}) do
                assert(part.x>=hover.x and part.x+part.width<=hover.x+hover.width)
                assert(part.y<=hover.y and part.y-part.height>=hover.y-hover.height)
            end
        end
    end
    checkRanks(21)
    teams.toggle()
    checkRanks(17)
    checkRosterLayer()
    click(1210,329)
    checkRosterLayer()
    assert(P.teams:IsShown() and not teams.classes[3].selected and #teams.sides[2].rows==2)
    local function checkMirror()
        local pool=P.teams.ui.pools.text
        local row={}
        for i=1,pool.used do
            local l=pool[i]
            if l.text=="Two" or l.text=="Three" or l.text=="R10" or l.text=="R6" then row[l.text]=l end
        end
        local function mirrored(left,right)
            assert(left.align=="LEFT" and right.align=="RIGHT")
            assert(left.x==teams.w-right.x-right.width and left.y==right.y)
        end
        mirrored(row.Two,row.Three)
        mirrored(row.R6,row.R10)
        assert(row.Two.x<row.R10.x and row.R6.x<row.Three.x)
    end
    checkMirror()
    teams.nextGrouping()
    checkMirror()
    teams.nextGrouping()
    assert(teams.grouping=="Rank" and teams.sides[1].rows[1].name=="Rank 10 (1)")
    assert(teams.sides[1].rows[3].name=="Rank 7 (1)")
    assert(teams.sides[2].rows[3].name=="Unknown rank (1)")
    teams.classes[3].choose()
    assert(#teams.sides[2].rows==0 and teams.sides[2].average=="6.0")
    teams.clear()
    teams.nextGrouping()
    teams.close()
    assert(P.window:IsShown() and not P.teams:IsShown())
    local nodes=model.context.nodes
    local labels=P.window.ui.pools.text
    for j=1,labels.used do
        assert(labels[j].text~="Open teams")
        assert(labels[j].text~="Under assault" and labels[j].text~="Other objectives")
    end
    if scene=="Basin" then
        assert(labelFor("Stables").x<570 and labelFor("Farm").x>570)
        assert(nodes[3].attacker=="Horde" and not nodes[3].faction)
        assert(labelFor("Lumber Mill").x>570)
        assert(math.abs(labelFor("Farm").y-labelFor("Lumber Mill").y)==35)
        assert(labelFor("Contested   "..nodes[3].status).y==labelFor("Lumber Mill").y)
        live.nodes[3].side,live.nodes[3].ends="Alliance",nil
        P.refresh()
        assert(labelFor("Lumber Mill").x<570 and labelFor("Contested").x<570)
        live.nodes[3].state,live.nodes[3].ends,live.nodes[3].side="Horde",nil,nil
        P.refresh()
        assert(labelFor("Lumber Mill").x>570)
        live.nodes[3].state="Neutral"
        P.refresh()
        assert(labelFor("Lumber Mill").x>570 and labelFor("Neutral").y==labelFor("Lumber Mill").y)
        checkLiveUpdates(live)
        -- Four events still fit when every base is in the same column.
        for _,n in ipairs(live.nodes) do n.state,n.ends,n.side="Alliance",nil,nil end
        P.refresh()
        local last=labelFor("Stables assaulted")
        assert(-last.y+last.height==737 and not pcall(labelFor,"Farm assaulted"))
        labelFor("No objectives held")
    elseif scene=="Pines" then
        assert(labelFor("Alliance flag").x<570 and labelFor("Horde flag").x>570)
        assert(labelFor("Taken by Horde").x<570 and labelFor("Taken by Alliance").x>570)
    elseif scene=="Isles" then
        assert(nodes[5].faction=="Alliance" and labelFor("Center flag").x<570)
    elseif scene=="Frost" then
        assert(not nodes[2].faction and nodes[3].attacker=="Horde")
        assert(labelFor(nodes[2].name).x<570 and labelFor(nodes[7].name).x>570)
        assert(labelFor(nodes[3].name).x>570 and labelFor(nodes[6].name).x<570)
        assert(not nodes[12].homeFaction and labelFor(nodes[12].name).x<570)
        for _,state in ipairs({"Unknown","Alliance","Horde"}) do
            for _,n in ipairs(live.nodes) do n.state,n.ends,n.side=state,nil,nil end
            P.refresh()
            labelFor("Team composition")
            for _,n in ipairs(live.nodes) do labelFor(n.name) end
        end
    end
end
-- Preview renders preserve submission order. In the client a background
-- sharing the artwork's sublayer can cover it after texture batching.
local function checkCardArt(x,compare)
    local textures=P.window.ui.pools.tex
    local top,height=compare and 150 or 376,compare and 602 or 206
    local image,body,border,inner,outer
    for i=1,textures.used do
        local t=textures[i]
        if t.x==x and -t.y==top and t.width==254 and t.height==height then border=t end
        if t.x==x+1 and t.width==252 then
            if t.texturePath:match(compare and "Covers%.tga$" or "Rows%.tga$") then image=t end
            if -t.y+t.height==top+height-1 then body=t end
        end
        if t.texturePath:match("Corner%.tga$") then
            if t.x==x and -t.y==top then outer=t end
            if t.x==x+1 and -t.y==top+1 then inner=t end
        end
    end
    assert(image and -image.y==top+1 and body and -body.y==top+1+image.height)
    assert(border.drawOrder<image.drawOrder and image.drawOrder<inner.drawOrder)
    assert(inner.drawOrder<outer.drawOrder and inner.width+1==outer.width)
    assert(inner.tint==border.tint)
end
local function checkCards(compare)
    local labels=P.window.ui.pools.text
    for i,e in ipairs(model.maps) do
        local x=236+(i-1)*270
        checkCardArt(x,compare)
        assert(not rawget(hitAt(x+60,450),"tip"))
        if compare then assert(not rawget(hitAt(x+150,715),"tip")) end
        local function expect(text,column)
            for j=1,labels.used do
                local l=labels[j]
                if (not column or l.x==column) and l.x>=x and l.x<x+254 and -l.y>=(compare and 445 or 430) and -l.y<(compare and 588 or 582) and l.text==text then return l end
            end
            error(e.name.." missing "..text)
        end
        if e.games>0 then
            local games,wins,rate=expect("Games"),expect("Wins"),expect("Win rate")
            assert(games.y==wins.y and wins.y==rate.y and games.x<wins.x and wins.x<rate.x)
            local function metric(header,value,key)
                local cell=expect(value,header.x)
                assert(cell.y>header.y and cell.width==header.width and cell.align=="CENTER")
                assert(cell.rgb==P.UI.statColors[key])
                assert(header.rgb==P.UI.palette.sub:lower())
            end
            metric(games,model.digits(e.games),"games")
            metric(wins,model.digits(e.wins),"wins")
            metric(rate,e.rate,"winRate")
        else expect("No games played") end
        local pace=compare and e.rates or e.summary
        if pace.hour then assert(expect(model.digits(pace.hour).." honor/h").rgb==P.UI.statColors.honorGained) end
        if pace.rpHour then
            local rp=expect(model.digits(pace.rpHour).." RP/h")
            assert(rp.rgb==P.UI.statColors.rp and rp.align=="RIGHT" and rp.x+rp.width==x+235)
        end
        if not pace.hour and not pace.rpHour then expect("No timed battles") end
        if e.rep then
            local points=expect(e.amount or "Maximum standing")
            local pct=expect(string.format("%.1f%%",e.rep*100))
            assert(expect(e.tier).y>points.y and points.y==pct.y and pct.align=="RIGHT")
            assert(points.x+points.width<=pct.x)
            if e.summary.repGained then expect("+"..model.digits(e.summary.repGained).." rep") end
        else expect("Reputation unavailable") end
    end
end
local function checkItemTooltip(x,y,expected)
    local icon=assert(hitAt(x,y))
    local link
    assert(type(icon.tip)=="function")
    icon.tip({SetHyperlink=function(_,value) link=value end})
    assert(link==expected,tostring(link).." instead of "..expected)
end
local function checkEquipment()
    local m=character.matches[22]
    local gear,links=m.gear,m.links
    local level,shift,insert=C_Item.GetDetailedItemLevelInfo,IsShiftKeyDown,ChatEdit_InsertLink
    local saved="|cff0070dd|Hitem:123:456|h[Saved helm]|h|r"
    local inserted
    C_Item.GetDetailedItemLevelInfo=function(key) if key==saved then return 69 end end
    IsShiftKeyDown=function() return true end
    ChatEdit_InsertLink=function(link) inserted=link end
    m.gear,m.links={}, {[1]=saved}
    for i=1,19 do m.gear[i]=100+i end
    model.match(m,nil,{tab=3})
    assert(labelFor("Saved helm").x==labelFor("Head").x)
    assert(labelFor("Item level  69").y==labelFor("Head").y)
    assert(#model.loadout==19 and labelFor("Ring 1").x>labelFor("Head").x)
    assert(labelFor("Feet").y<labelFor("Tabard").y)
    for i=2,19 do labelFor("Item #"..(100+i)) end
    assert(not rawget(hitAt(380,342),"tip"))
    checkItemTooltip(254,345,saved)
    checkItemTooltip(254,388,"item:102")
    click(380,342)
    assert(inserted==saved)
    inserted=nil
    click(254,345)
    assert(inserted==saved)
    P.interface.scroll(-1)
    labelFor("Saved helm")
    labelFor("Tabard")
    m.gear,m.links=nil,nil
    P.refresh()
    labelFor("No equipment saved")
    m.gear,m.links=gear,links
    C_Item.GetDetailedItemLevelInfo,IsShiftKeyDown,ChatEdit_InsertLink=level,shift,insert
    model.back()
end
local function checkQuests()
    local prior=C_QuestLog
    C_QuestLog={
        IsQuestFlaggedCompleted=function(id) return id<96919 end,
        IsOnQuest=function(id) return id==96919 end,
        GetQuestObjectives=function() return {{numRequired=25,numFulfilled=0}} end,
    }
    home()
    local title,week=labelFor("PvP Quest",936),labelFor("Week 8",936)
    assert(title.font==15 and title.rgb==P.UI.palette.sky:lower() and week.rgb==P.UI.palette.violet:lower())
    assert(title.x==956 and title.y==-9 and week.y==title.y)
    assert(week.align=="RIGHT" and week.x+week.width==1116 and title.x+title.width<week.x)
    local function checkBar(text,pct)
        local label=labelFor(text,936)
        assert(label.y==-33 and label.height==20)
        if pct then
            local percent=labelFor(string.format("%.1f%%",pct*100),936)
            assert(percent.y==label.y and percent.rgb==P.UI.palette.violet:lower())
        end
        local textures=P.window.ui.pools.tex
        local width=0
        for i=1,textures.used do
            local t=textures[i]
            if t.x==936 and t.y==-33 and t.drawOrder==-1 then
                assert(t.tint==P.UI.palette.questFill:lower())
                width=t.width
            end
        end
        assert(math.abs(width-180*(pct or 0))<.01)
    end
    checkBar("Arena kills  0/25",0)
    assert(not rawget(hitAt(1010,32),"tip"))
    local shift,getLink,insert,util,worldMap=IsShiftKeyDown,GetQuestLink,ChatEdit_InsertLink,ChatFrameUtil,OpenWorldMap
    local linked,opened,map,questID
    local link="|cffffff00|Hquest:96919:60|h[Field of Honor]|h|r"
    GetQuestLink=function(id) questID=id; if id==96919 then return link end end
    IsShiftKeyDown=function() return true end
    ChatEdit_InsertLink=function(value) linked=value; return true end
    OpenWorldMap=function(id) map=id end
    click(1010,32)
    assert(linked==link and model.page=="home")
    linked=nil
    local summary=P.summary
    P.summary=character.matches[23]
    P.refresh()
    labelFor("Up next")
    assert(not rawget(hitAt(1050,215),"tip"))
    click(1050,215)
    assert(linked==link and model.page=="home")
    P.summary=summary
    P.refresh()
    IsShiftKeyDown=shift
    click(1010,32)
    assert(model.page=="quests")
    local y=150+7*48+20
    IsShiftKeyDown=function() return true end
    ChatFrameUtil={InsertLink=function() return false end,OpenChat=function(value) opened=value end}
    click(450,y)
    assert(opened==link and not map)
    opened=nil
    click(450,y+48)
    assert(questID==96920 and not opened and not map)
    ChatFrameUtil.GetActiveWindow=function() return {} end
    click(450,y)
    assert(questID==96919 and not opened and not map)
    IsShiftKeyDown=shift
    questID=nil
    for i=1,10 do
        local rowY=150+(i-1)*48+20
        click(450,rowY)
        click(1100,rowY,"RightButton")
        assert(not map and not questID and model.page=="quests")
    end
    local oldLayers,oldTiles=C_Map.GetMapArtLayers,C_Map.GetMapArtLayerTextures
    C_Map.GetMapArtLayers=function(id)
        assert(id==1446)
        return {{layerWidth=1002,layerHeight=668,tileWidth=256,tileHeight=256}}
    end
    C_Map.GetMapArtLayerTextures=function(id,layer)
        assert(id==1446 and layer==1)
        return {101,102,103,104,105,106,107,108,109,110,111,112}
    end
    click(1180,100)
    assert(not map and model.page=="quests" and model.view.questLocation)
    labelFor("Wizzik Dustfizz")
    labelFor("Back to quests")
    local tiles=P.window.ui.pools.tex
    local count=0
    for i=1,tiles.used do
        local tex=tiles[i]
        if type(tex.texturePath)=="number" and tex.texturePath>=101 and tex.texturePath<=112 then
            count=count+1
            if tex.texturePath==112 then
                assert(tex.uv[2]==234/256 and tex.uv[4]==156/256)
            end
        end
    end
    assert(count==12)
    C_Map.GetMapArtLayerTextures=function() return {} end
    P.refresh()
    labelFor("Map unavailable")
    click(1180,100)
    assert(not map and not model.view.questLocation)
    C_Map.GetMapArtLayers,C_Map.GetMapArtLayerTextures=oldLayers,oldTiles
    GetQuestLink,ChatEdit_InsertLink,ChatFrameUtil,OpenWorldMap=getLink,insert,util,worldMap
    labelFor("Field of Honor     /     7 / 10 completed")
    labelFor("Show quest giver")
    assert(not P.world.search:IsShown())
    assert(labelFor("Week 8",nil,150).y==labelFor("0 / 25",1000).y)
    assert(labelFor("Week 9",nil,150).y==labelFor("Kill 200 players in Alterac Valley").y)
    assert(model.quests[9].reward=="+1,000 RP")
    assert(labelFor("+1,000 RP",896,150).rgb==P.UI.statColors.rp)
    assert(labelFor("0 / 25",1000).rgb==P.UI.palette.violet:lower())
    local previous
    for i=1,10 do
        local row=labelFor("Week "..i,nil,150)
        assert(not rawget(hitAt(450,10-row.y),"tip"))
        assert(row.height<=48 and -row.y+row.height<=750)
        assert(not previous or previous.y>row.y)
        previous=row
    end
    P.interface.scroll(-1)
    assert(labelFor("Week 1",nil,150).y==-150)
    labelFor("Week 10",nil,150)
    C_QuestLog.GetQuestObjectives=function() return {{numRequired=25,numFulfilled=13}} end
    P.refresh()
    checkBar("Arena kills  13/25",13/25)
    C_QuestLog.GetQuestObjectives=function() return {} end
    P.refresh()
    checkBar("In progress")
    C_QuestLog.ReadyForTurnIn=function() return true end
    P.refresh()
    checkBar("Arena kills  Ready",1)
    C_QuestLog.IsOnQuest=function() return false end
    P.refresh()
    checkBar("7 / 10 completed",.7)
    C_QuestLog.IsQuestFlaggedCompleted=function() return true end
    P.refresh()
    checkBar("10 / 10 completed",1)
    C_QuestLog=prior
    home()
end
-- Compare the visible heading (icon plus text) with the center of the
-- actual data cell. Matching right edges alone can leave a short value off center.
local function checkColumns(y,firstRow,left,right,keys)
    local pools=P.window.ui.pools
    local cells,icons={},{}
    for i=1,pools.text.used do
        local t=pools.text[i]
        if -t.y==firstRow and t.x>=left and t.x<right then cells[#cells+1]=t end
    end
    for i=1,pools.tex.used do
        local icon=pools.tex[i]
        if icon.x>=left and icon.x<right and -icon.y>y and -icon.y<y+34 then icons[#icons+1]=icon end
    end
    assert(#cells==#keys and #icons==#keys)
    for i,key in ipairs(keys) do
        local cell,icon=cells[i],icons[i]
        assert(icon.tint==P.UI.statColors[key])
        assert(cell.align=="CENTER" and icon.texturePath:find(P.UI.statIcons[key]..".tga",1,true))
        local label
        for j=1,pools.text.used do
            local t=pools.text[j]
            if -t.y==y and t.x>=cell.x and t.x<cell.x+cell.width then label=t end
        end
        assert(label and label.align=="CENTER")
        local start=icon.x+icon.width/2-label.font/2
        local finish=label.x+(label.width+label:GetStringWidth())/2
        assert(math.abs((start+finish)/2-(cell.x+cell.width/2))<.01,key)
        if label.text=="KB" or label.text=="HK" then
            local tip
            for j=1,pools.hits.used do
                local hit=pools.hits[j]
                if -hit.y==y and hit.x==cell.x then tip=hit.tip end
            end
            assert(tip and tip:find(label.text=="KB" and "Killing blows" or "Honor kills",1,true))
        end
    end
end
local function checkMatchRow()
    local row
    if model.page=="history" then
        row=labelFor("WG-23")
    else
        row=labelFor("Warsong Gulch",249,630)
        assert(row.width==208 and row.x==249 and row.font==16 and row.rgb==P.UI.palette.sky:lower())
        local title=labelFor("Recent matches")
        assert(title.font==19 and title.rgb==P.UI.palette.sky:lower())
        for _,id in ipairs({"WG-23","AB-22","AV-21"}) do assert(not pcall(labelFor,id)) end
    end
    local pools=P.window.ui.pools
    local library=model.page=="history"
    local match=hitAt(300,10-row.y)
    assert(rawget(match,"action") and not rawget(match,"tip"))
    local bookmark=hitAt(1280,16-row.y)
    assert(rawget(bookmark,"action") and not bookmark.tip)
    local resultX=library and 576 or 469
    local result=labelFor("Victory",resultX,-row.y)
    assert(result.x==resultX+4 and result.y==row.y-9 and row.x+row.width<resultX)
    local shift=library and 0 or 107
    local expected={[660-shift]="killingBlows",[790-shift]="honorGained",[920-shift]="rp"}
    for i=1,pools.text.used do
        local t=pools.text[i]
        if t.y==row.y and expected[t.x] then
            assert(t.rgb==P.UI.statColors[expected[t.x]])
            expected[t.x]=nil
        end
    end
    assert(not next(expected))
    local fade
    for i=1,pools.tex.used do
        local t=pools.tex[i]
        if t.y==row.y-1 and t.texturePath:match("MapFade%.tga$") then fade=t end
        if t.x>=660-shift and t.x<1020-shift and t.y<row.y and t.y>row.y-row.height then
            assert(not t.texturePath:match("Battle%.tga$") and not t.texturePath:match("Honor%.tga$") and not t.texturePath:match("Ranks%.tga$"))
        end
    end
    assert(fade and fade.x+fade.width<resultX)
    if library then
        checkColumns(150,184,660,1012,{"killingBlows","honorGained","rp"})
    else
        local units={}
        for i=1,3 do
            local m=model.s.matches[i]
            local y=-row.y+43*(i-1)
            local function metric(x,value,unit)
                local number=labelFor(value,x,y)
                local suffix=labelFor(unit,x,y)
                assert(number.x==x and -number.y==y and number.align=="RIGHT")
                assert(number.font==16 and number.x+number.width<suffix.x)
                assert(-suffix.y==y and suffix.font==13 and suffix.rgb==P.UI.palette.sub:lower())
                assert(not units[unit] or units[unit]==suffix.x)
                units[unit]=suffix.x
            end
            metric(553,model.digits(m.killingBlows),"KB")
            metric(683,model.honorText(m),"honor")
            metric(813,model.digits(m.rp),"RP")
            local duration=labelFor(model.clock(m.duration),913,y)
            local played=labelFor(model.stamp(m.ended),1007,y)
            assert(duration.x==913 and duration.rgb==P.UI.statColors.duration)
            assert(played.x==1007 and played.rgb==P.UI.palette.dim:lower())
        end
    end
end
local function checkReports()
    local start=P.start
    P.start=nil
    P.analytics.session()
    home()
    assert(not model.sessionStarted and model.session.n==0 and model.s.n==23)
    assert(labelFor("Field report").font==32)
    checkSideCard("Recent highlights")
    for _,index in ipairs({5,1,2}) do
        local best=model.context.highlights[index]
        local name=labelFor("Most "..best.label:lower())
        local value=labelFor(best.value,1180,130)
        assert(name.rgb==P.UI.palette.sub:lower() and name.font==14)
        assert(value.rgb==P.UI.statColors[best.key] and value.font==18)
    end
    local recent=model.context.recent
    assert(recent.n==5 and recent.w==4 and recent.l==1 and recent.k==105)
    assert(recent.matches[5]==character.matches[19] and model.s.n==23)
    click(1090,160)
    assert(model.m==character.matches[23])
    model.back()
    P.start=character.matches[17].ended
    P.analytics.session()
    P.refresh()
    checkSideCard("Session highlights")
    assert(model.context.recent.n==7)
    P.start=start
    P.analytics.session()
    home()
    assert(not pcall(navLabel,"Progress"))
    click(535,285) -- View progress on the Field report
    labelFor("RANK PROGRESS")
    local function checkStat(title,x,key)
        local label=labelFor(title,x,64)
        local icons=P.window.ui.pools.tex
        for i=1,icons.used do
            local t=icons[i]
            if t.x>=label.x-27 and t.x<label.x+label.width/2 and t.y<=label.y and t.y>label.y-label.height then
                if t.texturePath:find(P.UI.statIcons[key]..".tga",1,true) and t.tint==P.UI.statColors[key] then return end
            end
        end
        error("Missing stat icon for "..title)
    end
    for _,best in ipairs(model.bests) do
        checkStat(best.label,466,best.key)
        assert(labelFor(best.value,790,450).rgb==P.UI.statColors[best.key])
    end
    checkStat("Honor / hour",940,"honorGained")
    checkStat("RP / hour",940,"rp")
    for _,map in ipairs(model.maps) do labelFor(map.name,940) end
    click(1190,425)
    checkStat("Average queue",940,"queue")
    checkStat("Deaths",940,"deaths")
    checkStat("Weekly RP",940,"rp")
    click(980,425)
    click(1050,550)
    assert(model.page=="maps" and model.focus.scene=="Basin")
    home()
end
local function checkStudio()
    local s=model.s
    local oldRep=P.reputationInfo
    P.reputationInfo=function(scene)
        if scene=="Basin" then return "Faction",6,0,12000,3000 end
        if scene=="Frost" then return "Faction",8 end
    end
    home()
    checkReports()
    checkCards(false)
    local latest=character.matches[23]
    local rp,duration,honor=latest.rp,latest.duration,latest.honorGained
    latest.honorGained=725
    P.refresh()
    checkMatchRow()
    latest.honorGained=honor
    latest.rp,latest.duration=nil,nil
    P.refresh()
    local missing=labelFor("—",813,630)
    assert(missing.x==813 and missing.align=="CENTER" and missing.rgb==P.UI.palette.dim:lower())
    assert(labelFor("RP",813,630).y<missing.y and labelFor("—",913,630).rgb==missing.rgb)
    latest.rp,latest.duration=rp,duration
    P.refresh()
    click(495,650)
    assert(model.m==character.matches[23])
    model.back()
    click(1190,353)
    checkCards(true)
    local compare=labelFor("Compare battlegrounds")
    assert(compare.font==20 and compare.y==labelFor(model.queued and "Including queues" or "Battle time only").y)
    assert(labelFor("Reports").y==labelFor("Map details").y)
    model.toggleQueue()
    checkCards(true)
    model.toggleQueue()
    P.reputationInfo=oldRep
    home()
    local getZone,queues,prior=GetRealZoneText,P.queues,character.gearFilters
    click(570,474) -- Spotlight Arathi Basin
    assert(model.view.pick==2)
    checkSideCard("Map activity")
    assert(labelFor("Honor / hour",998).rgb==P.UI.palette.sub:lower())
    checkCardArt(506,false)
    click(505,285)
    assert(model.m==character.matches[22])
    model.back()
    assert(model.view.pick==2)
    assert(not pcall(labelFor,"QUICK LAUNCH"))
    local bottom=63
    local colors={OVERVIEW=P.UI.palette.accent:lower(),GEAR=P.UI.statColors.honorGained,MATCHES=P.UI.statColors.games}
    checkSelectedLink("Now",colors.OVERVIEW)
    for _,group in ipairs({{"OVERVIEW","Now","World PvP","Weekly quests"},{"GEAR","Rewards","Wishlist"},
        {"MATCHES","Battlegrounds","Library","Bookmarks"}}) do
        local heading=labelFor(group[1])
        assert(heading.x<208 and -heading.y>bottom)
        assert(heading.font==13 and heading.rgb==colors[group[1]])
        bottom=-heading.y+heading.height
        for i=2,#group do
            local link=navLabel(group[i])
            assert(-link.y>bottom and link.font==16)
            if group[i]~="Now" then assert(link.rgb==P.UI.palette.sub:lower()) end
            bottom=-link.y+link.height
        end
    end
    checkNavCount("Library",nil)
    checkNavCount("Bookmarks",0)
    checkNavCount("Wishlist",0)
    assert(-navLabel("Settings").y>bottom)
    assert(not pcall(labelFor,"GOALS"))
    clickNav("Weekly quests")
    assert(model.page=="quests")
    model.back()
    assert(model.view.pick==2)
    clickNav("Battlegrounds") -- Battlegrounds clears the featured map
    assert(model.page=="maps" and not model.focus)
    checkSelectedLink("Battlegrounds",colors.MATCHES)
    labelFor("Compare battlegrounds")
    click(570,425) -- Arathi Basin details
    assert(model.page=="maps" and model.focus.scene=="Basin")
    local bests,activity=labelFor("Personal bests"),labelFor("Recorded activity")
    assert(bests.y==activity.y and bests.height==48 and bests.font==activity.font)
    click(346,335)
    assert(model.page=="gear" and model.scope=="maps")
    checkSelectedLink("Rewards",colors.GEAR)
    home()
    click(1285,650)
    assert(character.matches[23].bookmarked)
    checkNavCount("Bookmarks",1)
    clickNav("Bookmarks")
    assert(model.page=="history" and model.view.saved)
    checkMatchRow()
    click(650,99)
    selectFilter("Warsong Gulch","All battlegrounds")
    click(1058,94)
    selectFilter("Longest first","Newest first")
    assert(model.view.saved and model.focus.scene=="Pines" and model.view.sort==3)
    click(298,207)
    assert(model.m==character.matches[23] and #model.view.sequence==1)
    click(1260,121)
    assert(not character.matches[23].bookmarked)
    checkNavCount("Bookmarks",0)
    model.back()
    assert(model.view.saved)
    clickNav("Library") -- All matches
    assert(not model.view.saved)
    assert(P.world.search.font==15)
    assert(labelFor("All battlegrounds").y==labelFor("Reset filters").y)
    checkMatchRow()
    local lastRow=labelFor("DI-12")
    assert(-lastRow.y+lastRow.height<=710 and -labelFor("Export CSV").y>710)
    click(805,205)
    assert(model.m==character.matches[23] and #model.view.sequence==23)
    assert(labelFor("Properties").rgb==P.UI.palette.sky:lower())
    assert(labelFor(model.clock(model.m.duration),1142).rgb==P.UI.statColors.duration)
    assert(labelFor(model.m.result,1142).rgb==P.UI.statColors.wins)
    assert(labelFor("Player").y==labelFor("Healing").y)
    checkColumns(316,350,442,962,{"killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained"})
    assert(labelFor("Damage").width>labelFor("KB").width)
    assert(labelFor("8,888",442).rgb==P.UI.statColors.damageDone)
    assert(labelFor("2,311",442).rgb==P.UI.statColors.healingDone)
    for _,key in ipairs({"killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained","rp","repGained"}) do
        assert(labelFor(model.digits(model.m[key]),1142).rgb==P.UI.statColors[key])
    end
    click(459,217)
    local event=labelFor(model.timeline[1].text,348,316)
    assert(not hitAt(369,330))
    event.IsTruncated=function() return true end
    P.refresh()
    assert(hitAt(369,330).tip==model.timeline[1].text)
    event.IsTruncated=nil
    P.refresh()
    assert(not hitAt(369,330))
    click(956,217)
    assert(model.m==character.matches[22] and model.view.tab==2)
    click(644,217)
    assert(model.view.tab==3)
    assert(labelFor("Item #124").x==labelFor("Ring 2").x)
    model.back()
    assert(model.page=="history")
    P.interface.scroll(-1)
    click(804,205)
    assert(model.m==character.matches[11])
    model.back()
    P.interface.scroll(1)
    click(650,99)
    local menu=P.window.filterMenu
    assert(menu:IsShown() and not model.focus and menu.ui.pools.hits.used==5)
    click(650,99)
    assert(not menu:IsShown() and not model.focus)
    click(650,99)
    P.refresh()
    assert(menu:IsShown())
    selectFilter("Alterac Valley","All battlegrounds")
    assert(model.focus.scene=="Frost")
    click(313,205)
    assert(model.m.map=="Alterac Valley" and model.m==character.matches[21])
    model.back()
    click(650,99)
    selectFilter("All battlegrounds","Alterac Valley")
    assert(not model.focus and #model.matches==23)
    click(650,99)
    menu.scripts.OnEvent(menu,"GLOBAL_MOUSE_DOWN")
    assert(not menu:IsShown() and not model.focus)
    click(1211,98)
    assert(not model.focus)
    local box=P.world.search
    box:SetText("WG-23")
    P.interface.searchChanged()
    click(650,99)
    selectFilter("Warsong Gulch","All battlegrounds")
    assert(model.query=="WG-23" and model.focus.scene=="Pines")
    click(307,204)
    assert(#model.view.sequence==1 and model.m==character.matches[23])
    model.back()
    assert(model.query=="WG-23")
    click(1245,106)
    assert(not model.focus and model.query=="")
    click(1046,96)
    assert(menu:IsShown() and menu.ui.pools.hits.used==4 and not model.view.sort)
    selectFilter("Oldest first","Newest first")
    click(304,206)
    assert(model.m==character.matches[1] and s.matches[1]==character.matches[23])
    model.back()
    click(1058,94)
    selectFilter("Highest honor","Oldest first")
    assert(model.view.sort==4)
    click(489,96) -- Losses ordered by honor
    click(321,205)
    assert(model.m==character.matches[21])
    home()
    -- A selected poster yields to changes in activity. The gear preview
    -- is temporary and the ordinary rewards browser retains saved filters.
    click(575,490)
    character.gearFilters={slot=3}
    GetRealZoneText=function() return "Stormwind City" end
    P.render()
    assert(model.context.kind=="city" and model.items and not model.view.pick)
    local favorites,prices=character.favorites,character.gearPrices
    local logic=P.interface.catalog.logic
    local getGain=logic.gain
    logic.gain=function(e) if e.id==272694 then return 7 end end
    character.favorites={272694,18241}
    character.gearPrices={[272694]={honor=character.honor+725,marks=0}}
    P.refresh()
    checkSideCard("Ready to buy")
    assert(model.favoriteCost:find("|cff"..P.UI.statColors.honorGained,1,true))
    assert(model.favoriteCost:find("|cff"..P.UI.statColors.marks,1,true))
    assert(labelFor(model.favoriteNeed).rgb==P.UI.palette.timerGold:lower())
    assert(model.favoriteCost:find("^2 wishlisted") and labelFor(model.favoriteCost))
    assert(model.favoriteNeed:find("725 honor",1,true))
    assert(model.favoriteTip:find("Requires Rank 11",1,true))
    character.gearPrices[272694].honor=100
    P.refresh()
    assert(model.items[1].id==272694 and model.items[1].gain=="+7 ilvl")
    assert(labelFor("100 honor",1045).rgb==P.UI.statColors.honorGained)
    checkItemTooltip(1010,180,"item:272694")
    assert(not hitAt(1100,180))
    assert(hitAt(1260,180).tip=="Remove from wishlist")
    logic.gain=getGain
    character.favorites,character.gearPrices=favorites,prices
    P.refresh()
    click(318,285)
    assert(model.page=="gear" and model.scope=="ranks" and character.gearFilters.slot==3)
    model.back()
    character.gearFilters=prior
    P.queues={
        {map="Warsong Gulch",wait=12},{map="Arathi Basin",wait=33,ready=true},
        {map="Alterac Valley",wait=3700,estimate=4000},{map="Darkspear Islands",wait=44,estimate=286},
    }
    P.render()
    assert(model.context.kind=="queue" and model.context.map.scene=="Basin")
    assert(labelFor("Weekly quests").width>=130)
    local waited,estimate=labelFor("00:44"),labelFor("04:46")
    checkSideCard("Active queues")
    assert(waited.rgb==P.UI.statColors.queue and estimate.rgb==P.UI.statColors.estimate)
    assert(labelFor("INVITATION READY").rgb==P.UI.palette.mint:lower())
    for title,value in pairs({Waited=waited,Estimate=estimate}) do
        local header=labelFor(title)
        assert(value.x==header.x and value.width==header.width and header.align=="CENTER" and value.align==header.align)
    end
    assert(waited.y==estimate.y and -waited.y+waited.height<=-labelFor("Battlegrounds",208).y)
    click(365,285)
    assert(model.m==character.matches[22])
    P.queues={}
    P.render()
    assert(model.page=="match" and model.m==character.matches[22])
    model.back()
    for i,name in ipairs(maps) do
        local live={map=name,duration=720,events={},deaths=1,observedDeaths=2}
        P.objectives.preview(live,true)
        P.d.live=live
        home()
        assert(model.context.kind=="live" and model.context.stats[3].value=="2")
        assert(model.context.map.scene==model.maps[i].scene and #model.context.nodes>0)
        for _,n in ipairs(model.context.nodes) do assert(not n.bind) end
        checkLive(live,model.context.map.scene)
    end
    P.teamMatch,P.teamRows=nil,nil
    P.d.live=nil
    P.summary=character.matches[23]
    P.view=3
    P.render()
    assert(model.context.kind=="result")
    checkSideCard("Up next")
    assert(labelFor("Victory",262,130).rgb==P.UI.statColors.wins)
    P.summary=character.matches[21]
    P.refresh()
    assert(labelFor("Defeat",262,130).rgb==P.UI.statColors.losses)
    P.summary=character.matches[23]
    P.refresh()
    click(492,285)
    assert(P.summary.bookmarked)
    click(492,285)
    assert(not P.summary.bookmarked)
    click(315,285)
    assert(model.m==P.summary)
    P.summary=nil
    P.queues,GetRealZoneText=queues,getZone
    home()
    clickNav("World PvP")
    assert(not rawget(hitAt(1031,358),"tip"))
    click(1031,358)
    assert(model.enemies[1].reason==model.reasons[1])
    assert(labelFor(model.reasons[1],960).rgb==P.UI.palette.violet:lower())
    assert(labelFor("Remove mark",960).rgb==P.UI.palette.red:lower())
    local lastReason=labelFor(model.reasons[#model.reasons])
    assert(-lastReason.y+lastReason.height < -labelFor("Remove mark").y)
    click(1062,661)
    assert(not model.enemies[1].reason)
    home()
    assert(model.s==s and model.context.kind=="field")
end
-- Verify the editor HUD still renders at live width without secure controls.
local function checkHUD(m,mode,width,cfg)
    local c=P.layout.frames[1].ui
    c.panelWidth=width or P.hud.ui.panelWidth
    c:begin()
    local height=P.layout.drawHUD(c,m,mode,cfg or P.cfg)
    c.frame:SetSize(c.panelWidth,height)
    c:finish()
    assert(height>0 and c.pools.text.used>0 and not c.pools.hits)
    return c.pools.text,height
end
local function checkResultHUD()
    local style=P.UI.hud
    local match={map="Alterac Valley",duration=7385,events={},killingBlows=0,honorableKills=56,
        damageDone=1234567,healingDone=4879,honorGained=745,rp=136}
    local cfg={showReputation=false}
    for _,width in ipairs({320,350,351,367,368,600}) do
        for _,result in ipairs({"Win","Loss","Partial","Unknown"}) do
            match.result=result
            local pool,height=checkHUD(match,3,width,cfg)
            local labels={}
            for i=1,pool.used do labels[pool[i].text]=pool[i] end
            assert(height==154 and labels.Result.y==-60 and labels.Duration.y==-60)
            local outcome,timer=labels[result],labels["123:05"]
            assert(outcome.width>=outcome:GetStringWidth() and timer.width>=timer:GetStringWidth())
            assert(outcome.align=="RIGHT" and timer.align=="RIGHT" and timer.rgb==P.UI.statColors.duration)
            assert(labels.Result.rgb==labels.Duration.rgb and labels.Result.font==style.body)
            assert(labels["0"].rgb==P.UI.statColors.killingBlows and labels["—"].rgb==P.UI.palette.dim:lower())
            local damage,healing=labels["1,234,567"],labels["4,879"]
            assert(damage.y==healing.y and labels.KB.y-damage.y==style.step)
            assert(healing.x+healing.width-damage.x-damage.width==(width-2*style.inset+style.gap)/2)
            for caption,text in pairs({KB="0",HK="56",Deaths="—",Damage="1,234,567",Healing="4,879"}) do
                local label,amount=labels[caption],labels[text]
                assert(label.font==(width<=350 and style.detail or style.body) and label.rgb==P.UI.palette.sub:lower())
                assert(label.align=="LEFT" and amount.align=="RIGHT" and amount.font==style.value)
                assert(label.y==amount.y and label.height==26 and amount.height==label.height)
                assert(label.x+label.width+style.gap==amount.x and amount.width>=amount:GetStringWidth())
            end
            local x,y=outcome.x,outcome.y
            local compact,h=checkHUD(match,1,width,cfg)
            assert(h==94 and not damage.visible)
            local found=false
            for i=1,compact.used do
                local label=compact[i]
                if label.text==result then found=label.x==x and label.y==y end
            end
            assert(found)
        end
    end
    -- Simulate a wider client font, then confirm pooled captions recover on resize.
    local pool=checkHUD(match,3,320,cfg)
    local duration
    for i=1,pool.used do
        if pool[i].text=="Duration" then duration=pool[i] end
    end
    duration.IsTruncated=function(self) return self:GetStringWidth()>self.width-4 end
    checkHUD(match,3,320,cfg)
    assert(duration.text=="Time")
    checkHUD(match,3,600,cfg)
    assert(duration.text=="Duration")
    duration.IsTruncated=nil
end
local function checkClassLeads()
    local c=P.UI.canvas(CreateFrame())
    local v={peak=12,classes={
        {label="Mage",left=12,right=2,selected=true},
        {label="Priest",left=0,right=1},
        {label="Rogue",left=2,right=2},
        {label="Hunter",left=3,right="—"},
        {label="Warrior",left=3,right=1},
        {label="Warlock",left=1,right=4},
    }}
    for _,row in ipairs(v.classes) do
        row.color=P.UI.classColors[P.UI.classIndex[row.label:upper()]]
    end
    for _,shape in ipairs({{334,35},{362,39},{362,43}}) do
        local w,step=unpack(shape)
        c:begin()
        P.studio.ui.teamClasses(c,v,0,0,w,step)
        c:finish()
        local dots={}
        for _,t in ipairs(c.pools.tex) do
            if t.visible and t.texturePath:match("Disc%.tga$") then dots[#dots+1]=t end
        end
        assert(#dots==4)
        local left,right,warrior,warlock=unpack(dots)
        assert(left.x==warrior.x and right.x==warlock.x,"Class lead dots must align across rows")
        local center=w/2
        local label=c.pools.text[3]
        assert(left.x>center-54 and left.x+left.width<label.x)
        assert(right.x>label.x+label.width and right.x+right.width<center+54)
        assert(left.x+left.width+right.x==2*center)
        assert(-left.y<step and -right.y>=step and -right.y<2*step)
        for i,row in ipairs({1,2,5,6}) do
            assert(dots[i].tint==v.classes[row].color and dots[i].tint==c.pools.text[row*3].rgb)
        end
    end
end
local function checkTeamBanner(mapIndex)
    local textures=P.teams.ui.pools.tex
    for i=1,textures.used do
        local t=textures[i]
        if t.texturePath:match("Rows%.tga$") then
            local l,r,top,bottom=unpack(t.uv)
            assert(t.x==0 and t.y==0 and t.width==teams.w and t.height==58)
            assert(top>(mapIndex-1)/4 and bottom<mapIndex/4)
            assert(math.abs((r-l)/(bottom-top)-teams.w/t.height)<.001)
            return
        end
    end
    error("Missing battleground banner")
end
local function hudTool(tip)
    local hits=P.hud.ui.pools.hits
    for i=1,hits.used do
        if hits[i].tip==tip then return assert(hits[i].action) end
    end
    error("Missing HUD control "..tip)
end
local function checkGearFilters()
    local function choose(label,current,choice)
        local y=-labelFor(label,208).y+26
        click(300,y+17)
        local menu=P.window.filterMenu
        assert(menu:IsShown() and y+38+menu.height<=model.h)
        if label=="Slot" then
            assert(menu.width==424 and menu.ui.pools.hits.used==16)
            assert(not menu.ui.pools.hits[2].scripts.OnEnter and not menu.submenu:IsShown())
        end
        P.refresh() -- A periodic dashboard refresh leaves the popup usable.
        selectFilter(choice,current)
    end
    local filter="Class & specialization"
    local originalCoords=CLASS_ICON_TCOORDS
    CLASS_ICON_TCOORDS={}
    for i,token in ipairs(P.UI.classes) do CLASS_ICON_TCOORDS[token]={i/16,(i+1)/16,0,.25} end
    local function badge(ui,label,size)
        local pool=ui.pools.tex
        for i=1,pool.used do
            local t=pool[i]
            if t.width==size and t.height==size and t.y==label.y-(label.height-size)/2
                and t.x+t.width<=label.x and label.x-t.x-size<=12 then return t end
        end
        error("Missing icon for "..label.text)
    end
    local function checkClassIcon(ui,label,size,token)
        local icon=badge(ui,label,size)
        local coords=CLASS_ICON_TCOORDS[token]
        if coords then
            assert(icon.texturePath:find("UI-CHARACTERCREATE-CLASSES",1,true))
            for i=1,4 do assert(icon.uv[i]==coords[i]) end
        else
            assert(icon.texturePath=="Interface\\Icons\\ClassIcon_"..token)
        end
    end
    local function openClass()
        click(300,42-labelFor(filter,208).y)
        local menu=P.window.filterMenu
        assert(menu:IsShown() and menu.width==212 and menu.ui.pools.hits.used==10)
        local labels=menu.ui.pools.text
        for i=2,labels.used do
            local label=labels[i]
            checkClassIcon(menu.ui,label,20,label.text:upper())
            assert(label.x==labels[1].x and -label.y+label.height<menu.height)
        end
        return menu
    end
    local function hover(menu,class,expected)
        local pools=menu.ui.pools
        local sub=menu.submenu
        local row
        for i=1,pools.text.used do
            if pools.text[i].text==class then row=pools.hits[i] end
        end
        local arrow=false
        for i=1,pools.tex.used do
            local t=pools.tex[i]
            if t.texturePath:match("Right%.tga$") and t.y<=row.y and t.y>row.y-row.height then arrow=true end
        end
        assert(arrow==(expected~=nil))
        function row:LockHighlight() self.locked=true end
        function row:UnlockHighlight() self.locked=false end
        function row:IsMouseOver() return true end
        row.scripts.OnEnter(row)
        row.IsMouseOver=nil
        assert(sub:IsShown()==arrow)
        if not arrow then return end
        assert(sub.x==menu and sub.y=="TOPRIGHT" and sub.ownerRow==row and row.locked)
        -- Both frame layers meet the class menu flush and curve only on the far edge.
        local edges=0
        local textures=sub.ui.pools.tex
        for i=1,textures.used do
            local t=textures[i]
            if t.texturePath:match("Tile%.tga$") and (t.uv[3]==0 or t.uv[4]==1) then
                assert(t.uv[1]>0 and (t.uv[2]==1)==(t.x>1))
                edges=edges+1
            end
        end
        assert(edges==8)
        local labels=sub.ui.pools.text
        local options={}
        local f=model.filters[1]
        local current=f.options[f.selected]==class and f.branches.selected
        for i=1,labels.used do
            options[i]=labels[i].text
            local icon=badge(sub.ui,labels[i],20)
            assert(icon.texturePath==P.itemIndicators.specTexture(class:upper(),options[i]))
            assert(labels[i].x+labels[i].width<=sub.width-25)
            local tint=options[i]==current and "violet" or "sub"
            assert(labels[i].rgb==P.UI.palette[tint]:lower())
        end
        assert(table.concat(options,",")==expected)
        return sub.ui.pools.hits
    end
    local function chooseSpec(class,expected,index)
        local menu=openClass()
        local hits=hover(menu,class,expected)
        P.refresh()
        -- A click in the child menu must survive the global outside-click handler.
        function menu.submenu:IsMouseOver() return true end
        menu.scripts.OnEvent(menu)
        assert(menu:IsShown())
        menu.submenu.IsMouseOver=nil
        local option=hits[index]
        option.scripts.OnClick(option,"LeftButton")
        assert(not menu:IsShown())
        menu.scripts.OnHide(menu)
        assert(not menu.submenu:IsShown())
    end
    local function verifyPage(wishlist)
        assert(not P.world.search:IsShown())
        assert((model.scope=="favorites")==wishlist)
        assert(model.filters[1].label=="Class & specialization")
        assert(table.concat(model.filters[1].options,",")==
            "All classes,Druid,Hunter,Mage,Paladin,Priest,Rogue,Shaman,Warlock,Warrior")
        for _,f in ipairs(model.filters) do
            assert(f.label~="Specialization" and (not wishlist or f.label~="Ranks"))
        end
        assert((model.favoriteCost~=nil)==wishlist)
        if wishlist then assert(model.favoriteCost:find("^%d+ wishlisted") and labelFor(model.favoriteCost)) end
        local labels=P.window.ui.pools.text
        for i=1,labels.used do
            local l=labels[i]
            assert(l.text~="View wishlist")
            if l.x>=208 then
                assert(l.text~="Wishlist" or wishlist and -l.y<64)
                if wishlist then assert(l.text~="Faction" and l.text~="Epic sets") end
            end
        end
    end
    clickNav("Rewards")
    verifyPage(false)
    local menu=openClass()
    -- The frame mock does not fire OnHide on its own.
    local sub=menu.submenu
    local hide=sub.Hide
    function sub:Hide()
        if self:IsShown() then self.scripts.OnHide(self) end
        hide(self)
    end
    hover(menu,"Druid","Balance,Feral,Restoration")
    local druid=sub.ownerRow
    assert(badge(sub.ui,sub.ui.pools.text[3],20).texturePath=="Interface\\Icons\\Spell_Nature_HealingTouch")
    -- Crossing Hunter diagonally into Druid's submenu should leave Druid open.
    local after,pending=C_Timer.After
    C_Timer.After=function(_,callback) pending=callback end
    local hunter=menu.ui.pools.hits[3]
    hunter.scripts.OnEnter(hunter)
    C_Timer.After=after
    pending()
    assert(sub:IsShown() and sub.ownerRow==druid and druid.locked)
    hover(menu,"Shaman","Elemental,Enhancement,Restoration")
    assert(not druid.locked)
    assert(badge(sub.ui,sub.ui.pools.text[3],20).texturePath=="Interface\\Icons\\Spell_Nature_MagicImmunity")
    hover(menu,"Mage")
    hover(menu,"Druid","Balance,Feral,Restoration")
    menu.submenu.scripts.OnUpdate(menu.submenu)
    assert(not menu.submenu:IsShown())
    hover(menu,"All classes")
    selectFilter("Warrior","Mage")
    assert(character.gearFilters.classIndex==1 and not character.gearFilters.spec)
    chooseSpec("Paladin","Holy,Retribution",1)
    checkClassIcon(P.window.ui,labelFor("Paladin • Holy",208),18,"PALADIN")
    assert(character.gearFilters.spec=="Holy" and character.gearFilters.classIndex==8)
    chooseSpec("Priest","Holy,Shadow",1)
    assert(character.gearFilters.spec=="Holy" and character.gearFilters.classIndex==5)
    menu=openClass()
    hover(menu,"Paladin","Holy,Retribution")
    hover(menu,"Priest","Holy,Shadow")
    selectFilter("Priest","Priest")
    menu.scripts.OnHide(menu)
    assert(not character.gearFilters.spec)
    local priestCount=#model.items
    chooseSpec("Priest","Holy,Shadow",2)
    assert(#model.items>0 and #model.items<priestCount)
    for _,item in ipairs(model.items) do
        local spec=P.rewards.specialty[item.id]
        assert(not spec or spec=="Shadow")
    end
    choose("Slot","All slots","Weapons")
    choose("Affordable","Off","On")
    local rewards=character.gearFilters
    assert(rewards.spec=="Shadow" and rewards.slot==14 and rewards.afford)
    clickNav("Wishlist")
    verifyPage(true)
    assert(character.wishlistFilters~=rewards)
    chooseSpec("Druid","Balance,Feral,Restoration",2)
    choose("Slot","All slots","Head")
    choose("Unlocked","Off","On")
    local wishlist=character.wishlistFilters
    assert(wishlist.spec=="Feral" and wishlist.slot==2 and wishlist.unlocked and not wishlist.afford)
    clickNav("Rewards")
    labelFor("Priest • Shadow",208)
    labelFor("Weapons")
    click(1190,99)
    assert(not rewards.slot and not rewards.spec and not rewards.afford)
    clickNav("Wishlist")
    checkClassIcon(P.window.ui,labelFor("Druid • Feral",208),18,"DRUID")
    CLASS_ICON_TCOORDS.DRUID=nil
    P.refresh()
    checkClassIcon(P.window.ui,labelFor("Druid • Feral",208),18,"DRUID")
    labelFor("Head")
    choose(filter,"Druid","All classes")
    assert(wishlist.classIndex==0 and not wishlist.spec)
    click(1190,99)
    assert(not wishlist.unlocked and not wishlist.slot and not wishlist.classIndex)
    assert(not rewards.classIndex and not rewards.unlocked)
    sub.Hide=nil
    CLASS_ICON_TCOORDS=originalCoords
end

local function checkRanks()
    local rank,honor,short,favorites=P.rank,character.honor,P.cfg.showShort,character.favorites
    P.rank,character.honor,P.cfg.showShort=1,100,true
    model.rewards("ranks")
    local locked=model.items[2]
    local warning="|cff"..P.UI.palette.red.."Missing Rank 2|r"
    assert(model.items[1].requirement=="Rank 1")
    assert(locked.requirement==warning and locked.short=="Missing 5,150 honor")
    character.favorites={locked.id}
    model.rewards("favorites")
    assert(model.items[1].requirement==warning and model.items[1].short==locked.short)
    assert(model.favoriteNeed:find("5,150 honor",1,true) and labelFor(model.favoriteNeed))
    assert(model.favoriteUnlocks:find("Rank 2",1,true) and labelFor(model.favoriteUnlocks))
    P.rank=2
    P.refresh()
    assert(model.items[1].requirement=="Rank 2")
    assert(not (model.favoriteUnlocks or ""):find("Rank 2",1,true))
    P.rank,character.honor,P.cfg.showShort,character.favorites=rank,honor,short,favorites
    model.rewards("ranks")
    local all=#model.items
    local function open()
        click(300,42-labelFor("Ranks",208).y)
        assert(P.window.filterMenu:IsShown())
    end
    local function toggle(rank)
        local menu=P.window.filterMenu
        local hits=menu.ui.pools.hits
        assert(hits.used==15 and menu:IsShown())
        hits[rank+1].scripts.OnClick(hits[rank+1],"LeftButton")
        assert(menu:IsShown())
        local selected=character.gearFilters.ranks
        local checks,trophies,badges=0,0,0
        local textures=menu.ui.pools.tex
        for i=1,textures.used do
            local t=textures[i]
            if t.texturePath:match("Check%.tga$") then checks=checks+1 end
            if t.texturePath:match("Ranks%.tga$") then trophies=trophies+1 end
            if t.texturePath:find("PvPRankBadges",1,true) then
                badges=badges+1
                assert(t.texturePath==("Interface\\PvPRankBadges\\PvPRank%02d"):format(badges))
                local row=hits[badges+1]
                assert(t.x==row.x+9 and t.y==row.y-6 and t.tint=="ffffff")
            end
        end
        assert(trophies==1 and badges==14)
        local expected,single=0
        for n in pairs(selected or {}) do expected,single=expected+1,n end
        local field=labelFor(model.filters[2].selected.summary,236,-labelFor("Ranks",208).y)
        local icons=P.window.ui.pools.tex
        local found=false
        for i=1,icons.used do
            local t=icons[i]
            if t.x>236 and t.x<field.x and t.y<field.y and t.y>field.y-field.height then
                if expected==1 then
                    found=t.texturePath==("Interface\\PvPRankBadges\\PvPRank%02d"):format(single)
                else found=t.texturePath:match("Ranks%.tga$") end
                if found then break end
            end
        end
        assert(found,"Incorrect rank summary icon")
        assert(checks==math.max(1,expected))
        for _,item in ipairs(model.items) do
            local required=tonumber(item.requirement:match("Rank (%d+)"))
            assert(required and (not selected or selected[required]))
        end
    end
    open()
    toggle(1)
    local first=#model.items
    assert(first>0 and first<all)
    P.refresh()
    toggle(5)
    local both=#model.items
    assert(both>first)
    toggle(1)
    assert(#model.items==both-first)
    toggle(5)
    assert(#model.items==all and not character.gearFilters.ranks)
    toggle(14)
    toggle(0)
    assert(#model.items==all)
    toggle(1)
    toggle(5)
    click(300,42-labelFor("Ranks",208).y)
    assert(not P.window.filterMenu:IsShown())
    labelFor("Ranks 1, 5")
    for _,scope in ipairs({"honor","sets","maps","favorites"}) do
        model.rewards(scope)
        for _,f in ipairs(model.filters) do assert(f.label~="Ranks") end
        if scope~="favorites" then assert(#model.items>0) end
    end
    assert(not character.wishlistFilters.ranks)
    model.rewards("ranks")
    assert(#model.items==both)
    local remember=P.cfg.remember
    P.cfg.remember=false
    model.rewards("ranks")
    assert(#model.items==all)
    open()
    local one=P.window.filterMenu.ui.pools.hits[2]
    one.scripts.OnClick(one,"LeftButton")
    assert(#model.items==first and character.gearFilters.ranks[5])
    model.rewards("ranks")
    assert(#model.items==all)
    P.cfg.remember=remember
    model.rewards("ranks")
    assert(#model.items==both)
    model.resetFilters()
    assert(#model.items==all and not character.gearFilters.ranks)
end

local function checkReputationCosts()
    local rep,favorites,short=P.reputationInfo,character.favorites,P.cfg.showShort
    local tier=4
    P.reputationInfo=function(scene)
        if scene=="Frost" then return "Faction",tier,0,3000,500 end
    end
    P.cfg.showShort=true
    model.rewards("maps",model.maps[1])
    local warning="|cff"..P.UI.palette.red.."Missing Friendly reputation|r"
    local item=model.items[1]
    assert(item.requirement:find(warning,1,true))
    character.favorites={item.id}
    model.rewards("favorites")
    assert(model.items[1].requirement:find(warning,1,true))
    assert((model.favoriteUnlocks or model.favoriteNeed):find("AV Friendly",1,true))
    for _,level in ipairs({5,8,false}) do
        tier=level
        P.refresh()
        assert(model.items[1].requirement:match("^Friendly"))
    end
    tier,P.cfg.showShort=4,false
    P.refresh()
    assert(model.items[1].requirement:match("^Friendly"))
    P.reputationInfo,character.favorites,P.cfg.showShort=rep,favorites,short
end

local function checkMarkCosts()
    local prices,honor,favorites=character.gearPrices,character.honor,character.favorites
    local getCount,getIcon,showShort=C_Item.GetItemCount,C_Item.GetItemIconByID,P.cfg.showShort
    local getInfo=C_Item.GetItemInfo
    C_Item.GetItemInfo=function(id) return "Test item "..id,"item:"..id,2 end
    local bag={[20559]=3,[20560]=0}
    C_Item.GetItemCount=function(id) return bag[id] end
    C_Item.GetItemIconByID=function(id) return id+9000 end
    P.cfg.showShort=true
    model.rewards("sets")
    local upgrade=model.items[1]
    local base,seal=unpack(upgrade.components)
    assert(base and seal)
    character.honor=100
    character.gearPrices={
        [base]={honor=500,mark=20559,marks=10},
        [seal]={honor=100,mark=20560,marks=4},
    }
    character.favorites={upgrade.id}
    bag[upgrade.id]=1
    local function verify()
        local item=model.items[1]
        assert(item.id==upgrade.id and item.short=="Missing 500 honor")
        assert(labelFor("100 / 600",480).y==-33 and labelFor("16.7%",480).y==-33)
        assert(item.marks[1].count==10 and item.marks[1].short==7)
        assert(item.marks[2].count==4 and item.marks[2].short==4)
        assert(not hitAt(600,209) and not hitAt(1080,209))
        checkItemTooltip(500,209,"item:"..upgrade.id)
        checkItemTooltip(1045,209,"item:20559")
        checkItemTooltip(1110,209,"item:20560")
        checkItemTooltip(1190,209,"item:"..base)
        checkItemTooltip(1230,209,"item:"..seal)
        assert(hitAt(1275,209).tip=="Remove from wishlist")
        local icons,ids=P.window.ui.pools.item,{}
        for i=1,icons.used do
            local t=icons[i]
            if t.x>=1040 and t.x<1170 and -t.y>=188 and -t.y<231 then ids[#ids+1]=t.texturePath end
        end
        assert(#ids==2 and ids[1]==20559+9000 and ids[2]==20560+9000)
        assert(item.owned)
        labelFor(P.UI.ownedLabel.." • "..item.requirement..(item.gain and "   •   "..P.UI.tooltip.color(item.gain,"mint") or ""))
        local tex=P.window.ui.pools.tex
        local gearBorder,remove=false,false
        for i=1,tex.used do
            local t=tex[i]
            if t.x>1265 and -t.y>=188 and -t.y<231 and t.texturePath:match("Minus%.tga$") then remove=true end
            if t.x==488 and -t.y==193 and t.texturePath:match("Tile%.tga$") then gearBorder=true end
            if t.x>=1040 and t.x<1170 and -t.y>=188 and -t.y<231 then
                assert(not t.texturePath:match("Tile%.tga$"),"unexpected mark border")
            end
        end
        assert(remove,"missing wishlist removal icon")
        assert(gearBorder,"missing equipment quality border")
        assert(labelFor("-7",1040).y==labelFor("-4",1040).y)
    end
    P.refresh()
    verify()
    model.rewards("favorites")
    verify()
    assert(labelFor(model.favoriteNeed) and model.favoriteNeed:find("11 marks",1,true))
    assert(model.favoriteNeed:find("7 AB",1,true) and model.favoriteNeed:find("4 AV",1,true))
    P.cfg.showShort=false
    P.refresh()
    local item=model.items[1]
    assert(not item.short and not item.marks[1].short and not item.marks[2].short)
    assert(#item.marks==2)
    checkItemTooltip(1045,209,"item:20559")
    P.cfg.showShort=true
    character.gearPrices[seal].mark=20559
    P.refresh()
    item=model.items[1]
    assert(#item.marks==1 and item.marks[1].count==14 and item.marks[1].short==11)
    labelFor("11 short",1040)
    bag[base]=1
    P.refresh()
    item=model.items[1]
    assert(labelFor("100 / 100",480).y==-33 and labelFor("100.0%",480).y==-33)
    assert(not item.short and item.marks[1].count==4 and item.marks[1].short==1)
    bag[20559]=nil
    P.refresh()
    assert(not model.items[1].marks[1].short)
    assert(model.favoriteNeed:find("AB ?",1,true))
    bag[20559]=4
    P.refresh()
    assert(not model.items[1].marks[1].short)
    bag[seal]=1
    P.refresh()
    assert(#model.items[1].marks==0 and model.items[1].price=="Both owned")
    assert(labelFor("100 / 25,000",480).y==-33)
    C_Item.GetItemInfo=getInfo
    character.gearPrices,character.honor,character.favorites=prices,honor,favorites
    C_Item.GetItemCount,C_Item.GetItemIconByID,P.cfg.showShort=getCount,getIcon,showShort
    home()
end

local function checkHeader()
    local rank,step,threshold,week,cap=P.rank,P.step,P.threshold,P.week,P.cap
    local honor,rp=P.d.honor,P.d.rp
    local start,earned,gain=P.start,P.earned,P.earnedRP
    P.start,P.earned,P.earnedRP=time()-1800,1234,321
    P.rank,P.step,P.threshold,P.week,P.cap=8,4250,7200,3850,18000
    P.d.honor,P.d.rp=9730,1750
    local getCount,getIcon=C_Item.GetItemCount,C_Item.GetItemIconByID
    C_Item.GetItemIconByID=function(id) return id+9000 end
    local amounts={[20560]=42,[20559]=0,[20558]=15,[274895]=127}
    C_Item.GetItemCount=function(id) return amounts[id] end
    local function verify()
        local labels=P.window.ui.pools.text
        local text={}
        for i=1,labels.used do
            local l=labels[i]
            if -l.y<64 then
                if l.x<208 then assert(l.text=="PvP Arsenal" and l.y==0 and l.height==63) end
                assert(l.text~="Now" and l.text~="In the capital" and l.text~="Search matches")
                assert(l.text~="1,750")
                if l.x>=664 and l.x<920 then assert(l.text=="Marks" or tonumber(l.text),"Unexpected mark label "..l.text) end
                text[#text+1]=l.text
            end
        end
        local header=table.concat(text,"|")
        for _,value in ipairs({"PvP Arsenal","Rank 8","4,250 / 7,200","59.0%","PvP Quest","9,730 / 25,000","38.9%","Marks"}) do
            assert(header:find(value,1,true),value)
        end
        local rpRate,honorRate=labelFor("642 RP/h"),labelFor("2,468/h")
        assert(rpRate.font==14 and rpRate.rgb==P.UI.statColors.rp)
        assert(honorRate.font==14 and honorRate.rgb==P.UI.statColors.honorGained)
        assert(labelFor("59.0%",224).rgb==rpRate.rgb and labelFor("38.9%",480).rgb==honorRate.rgb)
        assert(rpRate.x>labelFor("Rank 8",208).x and rpRate.x+rpRate.width<464)
        assert(honorRate.x>labelFor("Honor").x and honorRate.x+honorRate.width<664)
        assert(not header:find("Honor/h",1,true))
        assert(labelFor(model.periods[model.period],1132).width==62)
        local progress,balance=labelFor("4,250 / 7,200"),labelFor("9,730 / 25,000")
        assert(balance.font==progress.font and progress.font==13 and balance.y==progress.y)
        local marks,honor
        local bars,rateIcons={},{}
        local badge=0
        local textures=P.window.ui.pools.tex
        for i=1,textures.used do
            local t=textures[i]
            if -t.y<64 then
                assert(not t.texturePath:match("MoveCursor%.tga$"))
                if t.x<208 then
                    assert(not t.texturePath:match("Left%.tga$") and not t.texturePath:match("Play%.tga$"))
                    if t.x+t.width/2==34 and -t.y+t.height/2==32 then
                        badge=badge+1
                        local source=P.minimap.textures[badge]
                        assert(source.texturePath==t.texturePath and source.tint==t.tint)
                        assert(t.width==source.width and t.height==source.height and t.drawOrder==source.drawOrder)
                    end
                else assert(not t.texturePath:match("BattleHUD%.tga$")) end
            end
            if t.y==-33 and t.drawOrder==-2 then bars[t.x]=t end
            if t.y==-33 and t.drawOrder==-1 and t.x==224 then assert(t.tint==P.UI.palette.rankFill:lower()) end
            if -t.y<24 and t.texturePath:match("Marks%.tga$") then marks=t end
            if -t.y<24 and t.x>464 and t.texturePath:match("Honor%.tga$") then honor=t end
            if -t.y<64 and t.x>=208 and t.x<664 and t.texturePath:match("Clock%.tga$") then
                rateIcons[t.tint]=t
            end
        end
        assert(badge==4)
        assert(marks and honor and marks.width==honor.width and marks.y==honor.y)
        assert(marks.x-honor.x==labelFor("Marks").x-labelFor("Honor").x)
        assert(rateIcons[P.UI.statColors.honorGained].x>464)
        assert(rateIcons[P.UI.statColors.rp].x<464)
        assert(bars[480].width==168 and bars[480].height==bars[224].height)
        assert(bars[224].width==224 and bars[224].height==bars[936].height)
        local items=P.window.ui.pools.item
        local edge,gap
        for i,entry in ipairs(model.maps) do
            local icon=items[i]
            assert(icon.texturePath==entry.id+9000 and -icon.y<64)
            assert(icon.y<labelFor("Marks").y)
            if i>1 then assert(icon.x>items[i-1].x and icon.y==items[i-1].y) end
            assert(entry.marks==amounts[entry.id])
            local count=labelFor(tostring(entry.marks),664)
            assert(count.font==14 and count.y==progress.y and count.x==icon.x+24)
            assert(count.rgb==(entry.marks>0 and P.UI.statColors.marks or P.UI.palette.dim:lower()))
            if edge then
                gap=gap or icon.x-edge
                assert(gap>0 and math.abs(icon.x-edge-gap)<=1)
            end
            edge=count.x+count:GetStringWidth()
            assert(edge<920)
        end
        assert(not P.world.search:IsShown())
    end
    home()
    verify()
    local period=model.period
    click(1244,32)
    assert(model.period~=period)
    verify()
    click(1151,32)
    assert(model.period==period)
    clickNav("Battlegrounds")
    verify()
    model.settings(8)
    assert(model.page=="settings")
    verify()
    for _,option in ipairs(model.options) do assert(option.label~="Hourly rates") end
    assert(not rawget(hitAt(75,44),"tip"))
    click(75,44)
    assert(model.page=="home")
    model.history()
    assert(not rawget(hitAt(30,32),"tip"))
    click(30,32)
    assert(model.page=="home")
    C_Item.GetItemCount,C_Item.GetItemIconByID=getCount,getIcon
    P.rank,P.step,P.threshold,P.week=nil,nil,nil,nil
    P.refresh()
    assert(labelFor("Unavailable").rgb==P.UI.palette.sub:lower())
    P.rank,P.step,P.threshold,P.week,P.cap=rank,step,threshold,week,cap
    P.d.honor,P.d.rp=honor,rp
    P.start=time()
    P.refresh()
    assert(not model.sessionHonorHour and not model.sessionRPHour)
    P.start,P.earned,P.earnedRP=start,earned,gain
    home()
end

local function checkHonorBar()
    local favorites,prices,honor=character.favorites,character.gearPrices,character.honor
    local filters=character.wishlistFilters
    character.wishlistFilters={afford=true}
    character.favorites={272694,18241,272694}
    character.gearPrices={[272694]={honor=12000,marks=0},[18241]={honor=8000,marks=0}}
    character.honor=5000
    local function verify(text,percent,fraction,tip)
        local label=labelFor(text,480)
        assert(label.x==488 and label.y==-33)
        if percent then assert(labelFor(percent,480).y==label.y) end
        local tex,hits=P.window.ui.pools.tex,P.window.ui.pools.hits
        local width=0
        for i=1,tex.used do
            local t=tex[i]
            if t.x==480 and t.y==-33 and t.drawOrder==-1 then
                assert(t.tint==P.UI.palette.honorFill:lower())
                width=t.width
            end
        end
        assert(math.abs(width-168*fraction)<.01)
        for i=1,hits.used do
            local h=hits[i]
            if h.x==480 and h.y==-31 then
                assert(h.tip:find(tip,1,true),h.tip)
                return
            end
        end
        error("Missing honor bar tooltip")
    end
    home()
    verify("5,000 / 20,000","25.0%",.25,"15,000 honor still needed")
    click(620,43)
    assert(model.scope=="favorites" and #model.items==0)
    checkNavCount("Wishlist",2)
    verify("5,000 / 20,000","25.0%",.25,"Wishlist honor")
    character.honor=21000
    P.refresh()
    verify("21,000 / 20,000","100.0%",1,"Honor cost covered")
    character.gearPrices[272694].honor=22000
    P.refresh()
    verify("21,000 / 30,000","70.0%",.7,"Buy items in stages")
    character.favorites={}
    P.refresh()
    verify("21,000 / 25,000","84.0%",.84,"4,000 honor until cap")
    character.honor=24999
    P.refresh()
    verify("24,999 / 25,000","99.9%",24999/25000,"1 honor until cap")
    character.honor=25000
    P.refresh()
    verify("25,000 / 25,000","100.0%",1,"Honor cap reached")
    character.honor=nil
    P.refresh()
    verify("— / 25,000",nil,0,"Honor cap")
    character.favorites,character.gearPrices,character.honor=favorites,prices,honor
    character.wishlistFilters=filters
    home()
end

local function checkPortraits()
    local races={"Human","Dwarf","NightElf","Gnome","Orc","Troll","Tauren","Scourge","Skyborne","Skyborne"}
    for i,race in ipairs(races) do
        for sex=2,3 do
            local name=string.format("Avatar %02d",2*(i-1)+sex-2)
            local class=P.UI.classes[1+(2*(i-1)+sex-2)%#P.UI.classes]
            P.db.characters[name]={matches={},race=race,sex=sex,team=(i<=4 or i==9) and 1 or 0,classToken=class,
                rank=(2*(i-1)+sex-2)%15}
        end
    end
    local function verify(x,y,size,index)
        local tex=P.window.ui.pools.tex
        for i=1,tex.used do
            local t=tex[i]
            if t.x==x and t.y==-y and t.texturePath:match("Portraits%.tga$") then
                local l,r,top,bottom=unpack(t.uv)
                local col,row=index%4,math.floor(index/4)
                assert(t.width==size and t.height==size and t.tint=="ffffff")
                assert(l>col/4 and r<(col+1)/4 and r-l>.23)
                assert(top>row/5 and bottom<(row+1)/5 and bottom-top>.18)
                return
            end
        end
        error("Missing character portrait "..index)
    end
    home()
    verify(14,722,40,5)
    local function verifySidebar(rank)
        local name=labelFor(model.name,0,710)
        local detail=labelFor(rank,0,710)
        assert(name.font==16 and name.rgb==model.selectedCharacter.classColor)
        assert(detail.font==13 and detail.rgb==P.UI.statColors.rp)
        assert(name.x==detail.x and name.x>=64 and name.x+name.width<=174)
        assert(-name.y==722 and -detail.y+detail.height==762)
        assert(not rawget(hitAt(30,742),"tip"))
    end
    verifySidebar("Rank "..P.rank)
    click(30,742)
    assert(model.page=="characters")
    for index=0,19 do
        if index==15 then click(1280,741) end
        local slot=index%15
        local x,y=236+slot%3*360,150+math.floor(slot/3)*112
        verify(x+12,y+12,72,index)
        local class=1+index%#P.UI.classes
        local name=labelFor(string.format("Avatar %02d",index),x+100,y)
        local label=labelFor(P.UI.classNames[class],x+100,y+50)
        assert(not rawget(hitAt(x+100,y+22),"tip"))
        assert(name.font==22 and name.x==label.x and -name.y+name.height<=-label.y)
        assert(label.x==x+100 and label.rgb==P.UI.classColors[class])
        local rank=labelFor("Rank "..(index%15),label.x+label.width,y+50)
        assert(rank.y==label.y and rank.x+rank.width<=x+306)
        assert(rank.x-label.x-label:GetStringWidth()==36)
    end
    labelFor("Class unknown",236,150)
    click(640,295) -- Horde Skyborne woman on page two.
    assert(model.offline and model.name=="Avatar 19")
    verify(14,722,40,19)
    verifySidebar("Saved • Rank 4")
    -- Viewing an alt must not replace the logged-in character's live rank.
    local saved,live=character.rank,P.rank
    character.rank,P.rank=2,12
    P.db.characters["Avatar 15"].rank=nil
    click(30,742)
    click(1280,741)
    assert(labelFor("Rank —",236,150).y==labelFor("Warlock",236,150).y)
    assert(labelFor("Rank 12",236,150).y==labelFor("Mage",236,424).y)
    P.rank=13
    P.refresh()
    assert(labelFor("Rank 13",236,150).y==labelFor("Mage",236,424).y)
    character.rank,P.rank=saved,live
    for _,p in ipairs(model.characters) do if p.name==character.displayName then p.choose(); break end end
    assert(not model.offline)
    for _,p in ipairs(model.characters) do if p.name==alt.displayName then p.choose(); break end end
    assert(model.offline)
    model.settings(8)
    for _,r in ipairs(model.options) do
        if r.label=="Match export" or r.label=="New session" then
            assert(r.detail:find(P.d.displayName,1,true) and not r.detail:find(alt.displayName,1,true))
        end
    end
    for _,p in ipairs(model.characters) do if p.name==character.displayName then p.choose(); break end end
    assert(not model.offline)
    for i=0,19 do P.db.characters[string.format("Avatar %02d",i)]=nil end
    home()
end

local function checkDashboardScale()
    local f=P.window
    local default=f:GetScale()
    local hud=P.hud:GetScale()
    local getWidth,getHeight=UIParent.GetWidth,UIParent.GetHeight
    model.settings(1)
    local sliders=f.ui.pools.sliders
    local s=sliders[1]
    assert(sliders.used==1 and s:IsShown() and s.value==100 and s.min==50 and s.max==100)
    assert(s.step==1 and s.thumb.texturePath:match("Disc%.tga$"))
    assert(not hitAt(s.x+10,-s.y+10) and not P.cfg.dashboardScale)
    s:SetValue(79)
    assert(s.readout.text=="79%" and f:GetScale()==default)
    P.refresh()
    assert(s.value==79 and s.readout.text=="79%" and not P.cfg.dashboardScale)
    s.scripts.OnMouseUp(s,"LeftButton")
    assert(P.db.settings.dashboardScale==.79 and math.abs(f:GetScale()-default*.79)<.00001)
    assert(P.hud:GetScale()==hud and not P.cfg.hudScale)
    model.settings(8)
    assert(s:IsShown() and s.value==79)
    home()
    assert(not s:IsShown() and sliders.used==0)
    function UIParent:GetWidth() return 2560 end
    function UIParent:GetHeight() return 1440 end
    f.scripts.OnEvent(f,"DISPLAY_SIZE_CHANGED")
    model.settings(2)
    assert(s.value==79 and s.max==182)
    s:SetValue(140)
    s.scripts.OnMouseUp(s,"LeftButton")
    assert(f:GetScale()==1.4 and P.hud:GetScale()==hud)
    UIParent.GetWidth,UIParent.GetHeight=getWidth,getHeight
    f.scripts.OnEvent(f,"UI_SCALE_CHANGED")
    assert(f:GetScale()==default and s.value==100 and P.cfg.dashboardScale==1.4)
    click(320,659)
    assert(f:GetScale()==default and s.value==100 and P.cfg.dashboardScale==1)
    home()
end

local function checkSettingDependencies()
    local cfg=P.cfg
    local saved={}
    for k,val in pairs(cfg) do saved[k]=val end
    cfg.hidden,cfg.showAnnouncements,cfg.nearby=false,true,true
    cfg.showReputation,cfg.alertHideEmpty,cfg.buffReminder=false,false,false
    cfg.stealth,cfg.onlyKos,cfg.worldLog=false,false,false
    cfg.announcementsMuted,cfg.pingVolume,cfg.playerPing=true,75,true
    cfg.visibility=nil
    local function option(name)
        for _,r in ipairs(model.options) do if r.label==name then return r end end
        error(name)
    end
    local function blocked(r,reason)
        if type(r)=="string" then r=option(r) end
        assert(not r.change and not r.play and r.disabled:find(reason,1,true),r.label)
        local title=labelFor(r.label,488,150)
        assert(title.rgb==P.UI.palette.disabled:lower(),r.label)
        local hit=hitAt(title.x+1,-title.y+title.height/2)
        assert(not rawget(hit,"action") and hit.tip:find(reason,1,true),r.label)
    end
    model.settings(1)
    blocked("Hide Exalted","Reputation bar")
    blocked("Alterac Valley rep","Reputation bar")
    option("Reputation bar").change()
    assert(option("Hide Exalted").change)
    local mode=P.layout.viewFor("Alterac Valley")
    model.master.change()
    for _,r in ipairs(model.options) do if r~=model.master then blocked(r,"Battle HUD") end end
    local map=labelFor("Alterac Valley",488,500)
    for _,x in ipairs({754,810,864}) do
        local h=hitAt(x,-map.y+map.height/2)
        assert(not rawget(h,"action") and h.tip:find("Battle HUD"))
        h.scripts.OnClick(h,"LeftButton")
        h.scripts.OnClick(h,"RightButton")
    end
    assert(P.layout.viewFor("Alterac Valley")==mode and cfg.showReputation)
    model.settings(2)
    blocked("Open wheel on hover","Battle HUD")
    model.settings(1)
    model.master.change()
    assert(option("Hide Exalted").change and option("Alterac Valley rep").change)
    cmd("hud")
    blocked("Reputation bar","Battle HUD")
    cmd("hud")
    assert(option("Reputation bar").change)
    model.settings(2)
    model.master.change()
    for _,name in ipairs({"Battlegrounds","Alert duration","Visible alerts","Alert placement","Hide when empty","Raids"}) do
        blocked(name,"Battle Alerts")
    end
    assert(option("Open wheel on hover").change and option("Preview buff reminder").change)
    blocked("Buff reminder time","Missing buff reminder")
    option("Missing buff reminder").change()
    assert(option("Buff reminder time").change)
    model.settings(8)
    blocked("Test battle alert","Battle Alerts")
    assert(option("Diagnostics").change)
    model.settings(3)
    blocked("Player calls","Ping sound")
    blocked("Ping volume","Ping sound")
    assert(option("Play ping").change)
    model.master.change()
    assert(option("Ping volume").change and cfg.pingVolume==75 and cfg.playerPing)
    model.settings(4)
    model.master.change()
    for _,r in ipairs(model.options) do if r~=model.master then blocked(r,"Threat Tracker") end end
    model.settings(5)
    blocked("Click to target","Threat Tracker")
    assert(option("Track encounters").change)
    model.settings(6)
    for _,r in ipairs(model.options) do blocked(r,"Threat Tracker") end
    model.settings(4)
    model.master.change()
    model.settings(5)
    assert(not cfg.worldLog and option("Click to target").change)
    model.settings(6)
    blocked("Stealth sound","Stealth warnings")
    assert(option("Nearby enemy sound").play and option("Kill on Sight sound").play)
    model.settings(7)
    for _,r in ipairs(model.options) do assert(r.change) end
    for k in pairs(cfg) do if saved[k]==nil then cfg[k]=nil end end
    for k,val in pairs(saved) do cfg[k]=val end
    P.refresh()
end

local function checkSettingsLayout(i)
    local master=model.master
    assert((master~=nil)==(i<=6))
    if master then
        local title=labelFor(master.label,488,150)
        assert(title.font==20 and hitAt(1260,186).action==master.change)
    end
    -- All options are reachable at once, including map views and the
    -- independent reminder controls at the bottom of the old paged list.
    for _,r in ipairs(model.options) do
        local title=labelFor(r.label,488,150)
        assert(title.height-title.y<=700,r.label)
        local hit=hitAt(title.x+2,-title.y+title.height/2)
        assert(hit and rawget(hit,"action")==r.change,r.label)
    end
    for _,s in ipairs(model.sections) do
        local heading=labelFor(s.title or s.control.label,488,150)
        for _,r in ipairs(s.rows) do
            local label=labelFor(r.label,488,150)
            assert(label.x>heading.x and label.y<heading.y and label.font<heading.font,r.label)
        end
    end
    if i==1 then
        local area=labelFor("Battlegrounds",488)
        local areaY=-area.y+area.height/2
        local saved=P.layout.enabled(1,"pvp")
        local enabled=master.on
        click(1260,186)
        assert(model.master.on~=enabled)
        assert(P.layout.enabled(1,"pvp")==saved and not rawget(hitAt(area.x,areaY),"action"))
        click(1260,186)
        assert(model.master.on==enabled and P.layout.enabled(1,"pvp")==saved)
        local row=labelFor("Alterac Valley",488,500)
        local y=-row.y+row.height/2
        local mode=P.layout.viewFor("Alterac Valley")
        click(864,y)
        assert(P.layout.viewFor("Alterac Valley")==P.layout.nextView(mode))
        click(754,y)
        assert(P.layout.viewFor("Alterac Valley")==mode)
    elseif i==2 then
        local on=model.master.on
        click(1260,186)
        local preview=labelFor("Preview buff reminder",901)
        assert(model.master.on~=on and hitAt(preview.x,-preview.y+10).action)
        click(1260,186)
    end
end

local function checkStudioUI()
    home()
    assert(P.window.width==P.studio.width and P.window.height==P.studio.height)
    assert(P.window.ui.pools.text[1].fontPath==(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"))
    assert(P.UI.palette.shade)
    checkPortraits()
    checkHeader()
    checkClassLeads()
    checkDashboardScale()
    checkHonorBar()
    inspectMatch()
    checkEquipment()
    checkQuests()
    checkStudio()
    local s=model.s
    assert(s==P.analytics.summary(5) and #model.maps==4)
    for _,m in ipairs(model.maps) do
        assert(m.summary==s.byMap[m.name] and m.summary.objectives.Captures==3*m.summary.n)
        assert(m.bests[1].match==m.summary.matches[1])
    end
    for i=1,5 do model.setPeriod(i); assert(model.period==i and model.s==P.analytics.summary(i)) end
    explore()
    checkSettingDependencies()
    for i=1,8 do
        model.settings(i)
        assert(model.group==i and #model.options>0)
        checkSettingsLayout(i)
        local replay=labelFor("Replay tutorial")
        assert(replay.x+replay.width<labelFor("Edit HUD").x)
        if i==2 then
            click(replay.x+replay.width/2,-replay.y+17)
            local tutorial=P.tutorial
            assert(tutorial.active and tutorial.frame:IsShown() and not P.window:IsShown())
            assert(not P.db.tutorialStep and not P.layout.draft)
            local close=tutorial.frame.ui.pools.hits[1]
            close.scripts.OnClick(close,"LeftButton")
            assert(not tutorial.active and P.window:IsShown() and model.page=="settings" and model.group==i)
        end
        if i==1 then
            local option=model.options[1]
            local h=hitAt(500,168)
            assert(h.action and not rawget(h,"tip"))
            local detail=labelFor(option.detail,488,150)
            detail.IsTruncated=function() return true end
            P.refresh()
            assert(hitAt(500,168).tip:find(option.detail,1,true))
            detail.IsTruncated=nil
            P.refresh()
            assert(not rawget(hitAt(500,168),"tip"))
        end
        if i==2 then
            local function option(label)
                for _,row in ipairs(model.options) do
                    if row.label==label then return row end
                end
                error("Missing option "..label)
            end
            local duration=option("Alert duration")
            assert(duration.label=="Alert duration" and duration.value=="10s")
            duration.change("LeftButton")
            assert(option("Alert duration").value=="15s" and P.cfg.alertDuration==15)
            option("Alert duration").change("RightButton")
            assert(option("Alert duration").value=="10s" and P.cfg.alertDuration==10)
            assert(option("Visible alerts").label=="Visible alerts" and option("Visible alerts").value=="5")
            option("Visible alerts").change("LeftButton")
            assert(option("Visible alerts").value=="6" and P.cfg.alertRows==6)
            option("Visible alerts").change("RightButton")
            assert(option("Visible alerts").value=="5" and P.cfg.alertRows==5)
            local world=option("Open world").on
            option("Hide when empty").change("LeftButton")
            for _,label in ipairs({"Open world","Capital cities","Dungeons","Raids"}) do
                local row=option(label)
                assert(not row.change and row.disabled:find("Hide when empty"))
            end
            assert(option("Battlegrounds").change)
            option("Hide when empty").change("LeftButton")
            assert(option("Open world").on==world and option("Open world").change)
        end
        P.interface.scroll(-1)
    end
    model.world(1)
    local enemy=character.encounters[1]
    assert(not rawget(hitAt(280,171),"tip"))
    local name=labelFor(enemy.name,264)
    assert(name.font==16 and name.rgb==P.UI.palette.sky:lower())
    assert(labelFor(enemy.zone,464).rgb==P.UI.palette.sub:lower())
    local title=labelFor(enemy.name,960)
    assert(title.font==21 and title.rgb==model.enemies[1].color)
    assert(labelFor("Kill on Sight",960).rgb==P.UI.palette.sky:lower())
    assert(labelFor("Victory",764).rgb==P.UI.statColors.wins)
    local classColors=RAID_CLASS_COLORS
    RAID_CLASS_COLORS={ROGUE={r=1,g=1,b=0}}
    enemy.result="Death"
    P.refresh()
    assert(labelFor("Death",764).rgb==P.UI.statColors.deaths)
    enemy.spell="Test spell"
    P.refresh()
    assert(hitAt(280,171).tip:find("Test spell",1,true))
    enemy.spell=nil
    labelFor("Level 60   |cffffff00Rogue|r",264)
    RAID_CLASS_COLORS=classColors
    enemy.result="Encounter"
    P.refresh()
    assert(labelFor("Encounter",764).rgb==P.UI.palette.sub:lower())
    enemy.result="Victory"
    model.enemies[1].mark(model.reasons[1])
    model.world(3)
    assert(#model.enemies==0)
    labelFor("No rivals yet")
    model.world(2)
    assert(model.enemies[1].reason==model.reasons[1])
    local reason=labelFor(model.reasons[1],696)
    assert(reason.x+reason.width<940 and reason.rgb==P.UI.palette.timerGold:lower())
    model.enemies[1].mark("Rival")
    model.world(3)
    labelFor(P.UI.statText("games",1).." encounter",764)
    labelFor(P.UI.statText("wins",1).." win   /   "..P.UI.statText("deaths",0).." deaths",960)
    assert(#model.enemies==1 and model.enemies[1].wins==1)
    model.enemies[1].encounters()
    assert(model.filtered and model.enemies[1].result=="Victory")
    model.enemies[1].mark(nil)
    model.world(3)
    assert(#model.enemies==0 and #character.encounters==1)
    checkGearFilters()
    checkRanks()
    checkReputationCosts()
    checkMarkCosts()
    for _,scope in ipairs({"ranks","honor","sets"}) do
        model.rewards(scope)
        assert(#model.items>0,scope)
    end
    model.rewards("ranks")
    local item=model.items[1]
    assert(#model.items>12)
    local first=labelFor(item.name)
    assert(first.x==labelFor("Item").x)
    assert(first.font==15 and first.rgb==P.UI.palette.sky:lower() and first.y-labelFor(model.items[12].name).y==11*43)
    P.interface.scroll(-1)
    assert(labelFor(model.items[13].name).y==-190)
    P.interface.scroll(1)
    assert(hitAt(1270,209).tip=="Add to wishlist")
    click(1270,209)
    assert(model.items[1].saved)
    checkNavCount("Wishlist",1)
    model.rewards("favorites")
    assert(#model.items==1 and model.items[1].id==item.id)
    assert(labelFor(item.name).font==15)
    -- An item hidden by the slot filter still belongs to the wishlist.
    click(300,42-labelFor("Slot",208).y)
    selectFilter(item.slot=="Head" and "Shoulders" or "Head","All slots")
    assert(#model.items==0 and labelFor("No items in this view") and not hitAt(890,425))
    checkNavCount("Wishlist",1)
    model.resetFilters()
    click(1270,209)
    assert(#model.items==0 and labelFor("Your wishlist is empty"))
    checkNavCount("Wishlist",0)
    local link=hitAt(890,425)
    assert(link.action and not rawget(link,"tip"))
    click(link.x+20,425)
    assert(model.page=="gear" and model.scope=="ranks" and #model.items>0)
    model.rewards("honor")
    assert(not P.world.search:IsShown())
    local count=#model.items
    P.world.search:SetText("no such item")
    P.interface.searchChanged()
    assert(#model.items==count)
    model.resetFilters()
    click(780,100) -- Faction tab
    assert(model.scope=="maps" and model.rewardScene==model.maps[1].scene)
    for i,entry in ipairs(model.maps) do
        click(878,100)
        selectFilter(entry.name,model.maps[math.max(1,i-1)].name)
        assert(model.rewardScene==entry.scene and #model.items>0)
        assert(model.filters[1].label=="Class & specialization" and labelFor("Class & specialization").y==-150)
        for _,f in ipairs(model.filters) do assert(f.label~="Source") end
    end
    for _,entry in ipairs(model.maps) do
        model.rewards("maps",entry)
        assert(#model.items>0,entry.name)
        local standing=labelFor("Standing")
        click(300,42-standing.y)
        selectFilter("Honored","All rewards")
        click(300,42-standing.y)
        selectFilter("All rewards","Honored")
        model.map(entry)
        assert(model.focus.scene==entry.scene)
        model.history(entry)
        model.setResult(2); model.setResult(1)
        assert(#model.matches==entry.summary.n)
    end
    home()
    model.match(s.matches[1])
    assert(model.page=="match" and #model.roster==2)
    model.setTeam(2)
    assert(#model.roster==1 and model.roster[1].name=="Player")
    model.back()
    assert(model.page=="home")
    for _,p in ipairs(model.characters) do if not p.selected then p.choose(); break end end
    assert(model.offline and P.d==character and model.s.n==0)
    -- An older profile with no saved race or body type must not reuse the last portrait.
    local textures=P.window.ui.pools.tex
    for i=1,textures.used do assert(not textures[i].texturePath:match("Portraits%.tga$")) end
    assert(not model.sessionHonorHour and not model.sessionRPHour)
    assert(-labelFor("Maximum",208).y<64)
    assert(labelFor("—",334).y==-9 and labelFor("—",554).y==-9)
    for _,p in ipairs(model.characters) do if not p.selected then p.choose(); break end end
    assert(not model.offline and model.s==s)
    for i=1,3 do
        model.edit(i)
        assert(P.layout.selected==i and P.layout.draft)
        assert(editor.selected==i and editor.w==P.layout.window.width)
        assert(P.layout.frames[2]:IsShown())
        if i==2 then assert(editor.fields[1].value=="Separate") end
        local window=P.layout.window
        local function openMenu(x)
            local target=assert(hitAt(x,120,window))
            target.scripts.OnClick(target,"LeftButton")
            return window.filterMenu
        end
        local function preview(map,state)
            local menu=openMenu(map and 40 or 220)
            assert(menu~=P.window.filterMenu and menu:GetFrameLevel()>P.layout.input:GetFrameLevel())
            if map then
                assert(menu.ui.pools.hits.used==4)
                selectFilter(map,editor.maps[editor.map],window)
                assert(editor.maps[editor.map]==map)
            else
                local flags=editor.map==3 or editor.map==4
                assert(menu.ui.pools.hits.used==(flags and 16 or 15))
                assert(menu.ui.pools.text[4].text==(flags and "Flag carried" or "Battle Alerts"))
                selectFilter(state,editor.states[editor.state],window)
                assert(P.layout.state==state)
            end
        end
        preview("Warsong Gulch")
        preview(nil,"Flag carried")
        preview("Arathi Basin")
        assert(P.layout.state=="Objectives")
        editor.toggleGrid()
        if i==1 then
            for _,map in ipairs(editor.maps) do
                preview(map)
                for _,state in ipairs(editor.states) do preview(nil,state) end
            end
            assert(openMenu(40):IsShown())
            assert(not openMenu(40):IsShown())
            local menu=openMenu(220)
            menu.scripts.OnEvent(menu,"GLOBAL_MOUSE_DOWN")
            assert(not menu:IsShown())
        end
        if i==1 then
            local width=editor.fields[#editor.fields]
            width.edit(35,25,90,30)
            P.layout.input:SetText("550")
            P.layout.input.scripts.OnEnterPressed()
            assert(P.layout.draft.hudWidth==550 and P.cfg.hudWidth~=550)
            editor.fields[#editor.fields].change("RightButton")
            assert(P.layout.draft.hudWidth==549)
        else
            for n=1,3 do editor.fields[1].change("LeftButton") end
        end
        editor.reset()
        local menu=openMenu(220)
        assert(menu:IsShown())
        editor.cancel()
        assert(not P.layout.draft and not menu:IsShown())
    end
    for i,name in ipairs(maps) do
        P.cfg.hudWidth=i%2==0 and 320 or 600
        P.place()
        local live={map=name,duration=720,events={},killingBlows=8,honorableKills=34,deaths=1,observedDeaths=2}
        P.objectives.preview(live,name=="Darkspear Islands")
        P.cfg.alertRows=10
        P.objectives.previewAnnouncements(live)
        P.d.live=live
        P.render()
        assert(P.announcementPanel.ui.pools.text[2].text=="10",name)
        P.cfg.alertRows=nil
        P.objectives.previewAnnouncements(live)
        if name=="Arathi Basin" then
            P.iconMatch,P.mapIcons=live,{{file="Interface\\Minimap\\POIIcons",uv={0,.25,0,.25}}}
            P.view=2
            P.render()
            local count=0
            for _,texture in ipairs(P.hud.ui.pools.tex) do
                if texture.visible and texture.texturePath==P.mapIcons[1].file then
                    count=count+1
                    assert(texture.uv[2]==.25 and texture.tint=="ffffff")
                end
            end
            assert(count==2)
            P.iconMatch,P.mapIcons=nil,nil
        end
        for _,mode in ipairs({1,4,2}) do
            P.view=mode
            P.render()
            local alerts=P.announcementPanel
            assert(alerts:IsShown() and alerts.ui.pools.text[1].text=="Battle Alerts")
            for _,label in ipairs(P.hud.ui.pools.text) do
                assert(not label.visible or label.text~="Battle Alerts")
            end
            checkHUD(live,mode)
            local nextMode=P.layout.nextView(mode)
            hudTool("Show "..P.layout.views[nextMode])()
            assert(P.view==nextMode)
        end
        P.view=2
        P.render()
        for _,n in ipairs(live.nodes) do
            n.ends,n.span,n.state,n.side=nil,nil,"Controlled","Horde"
        end
        live.bars=nil
        P.render()
        checkHUD(live,2)
        P.teamMatch,P.teamRows=live,{}
        for j=1,80 do
            P.teamRows[j]={side=j%2,name="Player"..j,class=j%3==0 and "MAGE" or "ROGUE",rank=1+math.floor((j-1)/2)%14}
        end
        hudTool("Team composition")()
        if teams.compact then teams.toggle() end
        checkTeamBanner(i)
        assert(teams.sides[1].total==40 and #teams.sides[2].rows==40)
        local _,last,prev,nextPage=teams.slice(1,15)
        assert(last==15 and not prev and nextPage)
        nextPage()
        assert(teams.slice(1,15)==16 and teams.slice(2,15)==1)
        teams.nextGrouping()
        assert(teams.grouping=="Class" and #teams.sides[2].rows==42)
        teams.sides[1].rows[1].toggle()
        assert(teams.sides[1].rows[1].folded)
        teams.foldAll(true)
        assert(#teams.sides[1].rows==2)
        teams.foldAll(false)
        teams.nextGrouping()
        assert(teams.grouping=="Rank" and teams.sides[2].rows[1].name:find("Rank 14 ",1,true))
        teams.close()
        hudTool("Team composition")()
        assert(teams.grouping=="Rank")
        teams.sides[1].rows[1].toggle()
        assert(teams.sides[1].rows[1].folded and teams.sides[2].rows[1].folded)
        assert(teams.sides[2].rows[2].name=="Rank 13 (2)")
        teams.foldAll(true)
        assert(#teams.sides[1].rows==14 and #teams.sides[2].rows==14)
        teams.nextGrouping("RightButton")
        assert(teams.grouping=="Class" and #teams.sides[1].rows==42)
        teams.nextGrouping()
        assert(#teams.sides[1].rows==14)
        teams.foldAll(false)
        teams.nextGrouping()
        assert(teams.grouping=="None" and teams.slice(1,15)==1)
        teams.toggle()
        assert(teams.compact and P.teams.width==P.studio.compactWidth)
        checkTeamBanner(i)
        teams.classes[3].choose()
        assert(not teams.compact and teams.classes[3].selected and #teams.sides[1].rows<42)
        teams.toggle()
        teams.classes[3].choose()
        assert(not teams.compact and teams.classes[3].selected)
        teams.clear()
        assert(not teams.classes[3].selected and #teams.sides[1].rows==40)
        teams.close()
        P.teamMatch,P.teamRows=nil,nil
    end
    P.cfg.hudWidth=nil
    P.place()
    P.d.live=nil
    P.summary=s.matches[1]
    P.view=3
    P.render()
    local expand,dashboard
    for _,hit in ipairs(P.hud.ui.pools.hits) do
        if hit.visible then
            if hit.tip=="Expand or collapse" then expand=hit end
            if hit.tip=="Open dashboard" then dashboard=hit end
        end
    end
    assert(expand and dashboard and expand.x+expand.width<dashboard.x)
    assert(dashboard.x==P.hud.ui.panelWidth-33 and dashboard.action)
    P.window:Hide()
    dashboard.action()
    assert(P.window:IsShown())
    checkHUD(P.summary,3)
    checkResultHUD()
    P.summary=nil
    P.render()
    checkHUD(nil,1)
    assert(P.d==character and P.analytics.summary(5)==s and #character.matches==23)
end

home()
assert(labelFor("Ready for battle").rgb==P.UI.palette.mint:lower())
explore()
assert(model.s.n==0)
checkCards(false)
-- The fixture injects matches directly without the usual battleground entry event.
P.startSession()
fixture()
checkStudioUI()
cmd("gear")
cmd("settings")
cmd("edit")
assert(P.layout.draft and P.layout.window.width==P.studio.editorWidth)
P.layout.close(false)
P.window:Hide()
P.minimap.scripts.OnClick(P.minimap,"LeftButton")
assert(P.window:IsShown() and P.window.width==P.studio.width)
assert(tickers==1)
print("Studio passed")
