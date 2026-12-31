local _,P=...
local UI=P.UI
local original={title="Original",key="original",icon="Overview",caption="Classic overview"}
local studio=P.studio
if not (studio and studio.draw and studio.hudBackdrop and studio.editor and studio.teams) then
    print("Forever PvP • Studio Dark is incomplete. Reinstall the entire ForeverPvP folder.")
    studio=nil
end
local byKey={original=original,studiodark=studio}
P.designs={original,studio}

-- Older standalone interface folders may still load after the bundled UI.
function ForeverPvP_RegisterDesign() end

local backgrounds={}
function P.background(texture,key)
    backgrounds[texture]=key
    texture:SetColorTexture(UI.rgb(key))
    return texture
end
local function activate(choice)
    P.design=choice~=original and choice or nil
    UI.palette,UI.font=choice.palette,choice.font
    for texture,key in pairs(backgrounds) do texture:SetColorTexture(UI.rgb(key)) end
    if P.copy then
        P.copy.heading:SetTextColor(UI.rgb("text"))
        P.copy.edit:SetTextColor(UI.rgb("text"))
    end
end
function P.initDesign()
    if not P.cfg.design or P.cfg.design=="studio" then P.cfg.design="studiodark" end
    activate(byKey[P.cfg.design] or original)
end
function P.selectDesign(key)
    local choice=byKey[key:lower()]
    if not choice then
        print("Forever PvP • Design unavailable. Type /fpvp ui for enabled designs.")
        return
    end
    if P.read(InCombatLockdown) then
        print("Forever PvP • Change your design after combat.")
        return
    end
    if choice~=(P.design or original) then
        activate(choice)
        P.interface.reset()
        P.world.menu:Hide()
        if P.teams then P.teams:Hide() end
    end
    P.cfg.design=choice.key
    return true
end
