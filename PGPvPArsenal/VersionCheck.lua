local addon,P=...
local read=P.read
local channels={PARTY=true,RAID=true,INSTANCE_CHAT=true,GUILD=true}

-- Only accept canonical, three-part releases. Never print arbitrary peer text.
local function numberOf(version)
    if type(version)~="string" or #version>14 then return end
    local a,b,c=version:match("^(%d+)%.(%d+)%.(%d+)$")
    if not a or #a>4 or #b>4 or #c>4 then return end
    a,b,c=tonumber(a),tonumber(b),tonumber(c)
    if version==a.."."..b.."."..c then return (a*10000+b)*10000+c end
end

local function member(channel)
    if channel=="GUILD" then return read(IsInGuild) end
    if channel=="INSTANCE_CHAT" then return read(IsInGroup,LE_PARTY_CATEGORY_INSTANCE or 2) end
    local home=LE_PARTY_CATEGORY_HOME or 1
    return read(IsInGroup,home) and (channel=="RAID")==read(IsInRaid,home)
end

function P.startVersionCheck()
    local chat=C_ChatInfo
    local version=read(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata,addon,"Version")
    local installed=numberOf(version)
    if not installed or not chat or not chat.SendAddonMessage or not chat.RegisterAddonMessagePrefix then return end
    local result=read(chat.RegisterAddonMessagePrefix,addon)
    if result~=true and result~=0 and not read(chat.IsAddonMessagePrefixRegistered,addon) then return end

    local realm=read(GetNormalizedRealmName) or GetRealmName()
    local function identity(sender)
        if not sender:find("-",1,true) then sender=sender.."-"..realm end
        return sender:gsub("%s",""):lower()
    end
    local me=identity(UnitName("player"))
    local notified=math.max(installed,numberOf(P.db.lastUpdateNotice) or 0)
    local first,order={},{}
    local function observe(sender,v,n)
        if n<=notified then return end
        if not first[v] then
            -- Bound unconfirmed reports and keep all peer identities in memory only.
            if #order>=32 then first[table.remove(order,1)]=nil end
            order[#order+1]=v
            first[v]=sender
        elseif first[v]~=sender then
            notified=n
            P.db.lastUpdateNotice=v
            print("PvP Arsenal • "..P.phrase("Version {1} is available. You have {2}. Update through CurseForge or GitHub.",v,version))
        end
    end

    -- Q advertises our version on joining. Only newer clients answer with V.
    -- Stagger sends, coalesce roster changes and never reply to a reply.
    local joined,pending,nextReply={},{},{}
    local function queue(channel,kind)
        if pending[channel] then return end
        local function send()
            if pending[channel]~=send then return end
            pending[channel]=nil
            if not member(channel) or InCombatLockdown() then return end
            if chat.InChatMessagingLockdown and read(chat.InChatMessagingLockdown)~=false then return end
            if chat.AreOutgoingAddonChatMessagesRestricted and read(chat.AreOutgoingAddonChatMessagesRestricted)~=false then return end
            -- Don't retry a rejected send on every subsequent roster change.
            if kind=="Q" then joined[channel]=true else nextReply[channel]=GetTime()+15 end
            read(chat.SendAddonMessage,addon,kind..":"..version,channel)
        end
        pending[channel]=send
        -- One delayed response covers everyone who joined during the cooldown.
        local delay=1+math.random()*2
        if nextReply[channel] then delay=math.max(delay,nextReply[channel]-GetTime()) end
        C_Timer.After(delay,send)
    end
    local function refresh()
        for channel in pairs(channels) do
            if not member(channel) then
                joined[channel],pending[channel],nextReply[channel]=nil,nil,nil
            elseif not joined[channel] then
                queue(channel,"Q")
            end
        end
    end
    local frame=CreateFrame("Frame")
    frame:SetScript("OnEvent",function(_,event,prefix,text,channel,sender)
        if event~="CHAT_MSG_ADDON" then return refresh() end
        if issecretvalue and issecretvalue(prefix) or prefix~=addon then return end
        if issecretvalue and (issecretvalue(text) or issecretvalue(channel) or issecretvalue(sender)) then return end
        if not channels[channel] or type(sender)~="string" or sender=="" or type(text)~="string" or #text>16 then return end
        local kind,v=text:match("^([QV]):(.+)$")
        local n=numberOf(v)
        if not n or n==installed or not member(channel) then return end
        local peer=identity(sender)
        if peer==me then return end
        if n>installed then
            observe(peer,v,n)
        elseif kind=="Q" then
            queue(channel,"V")
        end
    end)
    for _,event in ipairs({"CHAT_MSG_ADDON","PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","PLAYER_GUILD_UPDATE","PLAYER_REGEN_ENABLED"}) do
        frame:RegisterEvent(event)
    end
    refresh()
end
