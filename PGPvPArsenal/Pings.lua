local addon,P=...
local folder="Interface\\AddOns\\"..addon.."\\Media\\Pings\\"
local handle
local styles={"Original","Boosted","Double Ping","Rising Ping"}
local prefixes={"","Boost","Double","Rising"}

function P.pingStyle(step)
    local index=P.cfg.pingStyle
    if not styles[index] then index=1 end
    if step then
        index=(index-1+step)%#styles+1
        P.cfg.pingStyle=index
    end
    return styles[index],prefixes[index]
end

function P.initPings()
    local cfg=P.cfg
    if cfg.playerPing==nil then cfg.playerPing=cfg.playerVoice end
    if cfg.gamePing==nil then cfg.gamePing=cfg.gameVoice end
    if cfg.pingVolume==nil then cfg.pingVolume=cfg.voiceVolume end
    cfg.playerVoice,cfg.gameVoice,cfg.voiceVolume=nil,nil,nil
    cfg.femaleVoice,cfg.pingOnly,cfg.mutedVoiceLines=nil,nil,nil
end

function P.announcementsMuted()
    local cfg=P.cfg
    return cfg.announcementsMuted or cfg.pingVolume==0 or not (cfg.playerPing or cfg.gamePing)
end

function P.toggleAnnouncementAudio()
    local cfg=P.cfg
    if P.announcementsMuted() then
        cfg.announcementsMuted=false
        if cfg.pingVolume==0 then cfg.pingVolume=100 end
        if not (cfg.playerPing or cfg.gamePing) then cfg.playerPing,cfg.gamePing=true,true end
    else
        cfg.announcementsMuted=true
        if handle and StopSound then StopSound(handle) end
        handle=nil
    end
end

local function play()
    local level=P.cfg.pingVolume or 100
    if level==0 or not PlaySoundFile then return end
    local _,prefix=P.pingStyle()
    local extension=prefix=="" and level~=100 and ".ogg" or ".wav"
    local ok,id=PlaySoundFile(folder..prefix..level..extension,"SFX")
    handle=id
    return ok
end

function P.ping(m,category)
    if m and m==P.d.live and not m.result and P.cfg[category] and not P.announcementsMuted() then play() end
end

function P.playPingSample()
    if P.cfg.pingVolume==0 then
        print("PvP Arsenal • "..P.L("Raise Ping volume to hear the sample."))
    elseif not play() then
        print("PvP Arsenal • "..P.L("Check Sound Effects and volume in WoW's Audio options."))
    end
end
