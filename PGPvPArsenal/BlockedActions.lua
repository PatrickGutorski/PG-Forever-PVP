local addon,P=...
local A={}
P.actions=A
local read=P.read
local recent,incidents,reported={},{},{}
local last
local function remember(entry)
    if #incidents>=10 then table.remove(incidents,1) end
    incidents[#incidents+1]=entry
end

function A.start()
    -- A block during startup can arrive before PLAYER_LOGIN.
    local pending=incidents
    incidents=P.db.blockedActions or {}
    P.db.blockedActions=incidents
    if pending~=incidents then
        for _,entry in ipairs(pending) do remember(entry) end
    end
end

-- Keep only fixed action labels in memory. Never pass chat, names or macro text.
function A.note(label)
    local now=read(GetTime) or time()
    local prev=recent[#recent]
    if prev and prev.label==label and now-prev.at<.15 then return end
    if #recent>=16 then table.remove(recent,1) end
    recent[#recent+1]={at=now,label=label}
end

local function trail(now)
    local lines={}
    for _,step in ipairs(recent) do
        local age=now-step.at
        if age>=0 and age<=20 then lines[#lines+1]=("%.2fs ago  %s"):format(age,step.label) end
    end
    return table.concat(lines,"\n")
end

-- WoW can dispatch the event after the original call has returned. Keep only
-- source locations and named native functions, never inline scripts or arguments.
local function locations()
    local stack=read(debugstack,3,18,4)
    if type(stack)~="string" then return "" end
    local lines={}
    for line in stack:gmatch("[^\r\n]+") do
        local source=line:gsub('^%[string "@',''):gsub('^%[','')
        local file,n=source:match('^[%w_%.%/\\%-]-([%w_.%-]+%.lua)["%]]*:(%d+)')
        local native=line:match("^%[C%]: in function ['`<]([%w_.]+)")
        if file then
            local folder=source:match("^[%w_%.%/\\%-]-AddOns[/\\]([%w_.%-]+)[/\\]")
            lines[#lines+1]=(folder and folder:sub(1,48).."/" or "")..file:sub(-64)..":"..n:sub(1,8)
        elseif native then lines[#lines+1]="C/"..native:sub(1,64) end
        if #lines>=16 then break end
    end
    return table.concat(lines,"\n")
end

local function context()
    local state={read(InCombatLockdown) and "combat" or "out of combat"}
    if read(UnitIsDeadOrGhost,"player") then state[#state+1]="dead or ghost" end
    local m=P.d and P.d.live
    if m then
        state[#state+1]=m.map or "battleground"
        state[#state+1]="HUD view "..(P.view or "?")
    end
    if P.window and P.window:IsShown() then state[#state+1]="dashboard "..P.interface.pageName() end
    if P.teams and P.teams:IsShown() then state[#state+1]="team composition" end
    if P.layout and P.layout.draft then state[#state+1]="Edit HUD" end
    if P.layout and P.layout.moving then state[#state+1]="dragging HUD" end
    if P.tutorial and P.tutorial.active then state[#state+1]="tutorial" end
    return table.concat(state,", ")
end

function A.blocked(event,name)
    name=type(name)=="string" and name:match("^[%w_.:()]+") or "unknown action"
    name=name:sub(1,96)
    local now=read(GetTime) or time()
    -- Collapse bursts without losing the first stack or flooding chat.
    if last and last.event==event and last.name==name and now-last.at<2 then
        last.count=last.count+1
        return
    end
    local version=read(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata,addon,"Version")
    last={at=now,stamp=time(),event=event,name=name,count=1,version=version or "?",
        context=context(),recent=trail(now),stack=locations()}
    remember(last)
    if not reported[name] then
        reported[name]=true
        print("PvP Arsenal • "..event.." • "..name.." • /pvpa blocked")
    end
end

function A.report()
    local out={}
    for i=#incidents,1,-1 do
        local r=incidents[i]
        out[#out+1]=date("%Y-%m-%d %H:%M:%S",r.stamp).."  "..r.event.."  "..r.name.."  x"..r.count
        out[#out+1]="PvP Arsenal "..r.version.."  "..r.context
        if r.recent~="" then out[#out+1]="Recent activity\n"..r.recent end
        out[#out+1]=r.stack~="" and "Event stack\n"..r.stack or "No stack available"
        out[#out+1]=""
    end
    if #out==0 then out[1]="No blocked actions recorded for PvP Arsenal." end
    return out
end
