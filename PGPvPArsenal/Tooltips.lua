local _,P=...
local UI=P.UI
local T={}
UI.tooltip=T

-- Use the client's tooltip fonts and wrapping. Native item links and equipped
-- items still go through SetHyperlink / SetInventoryItem without modification.
function T.title(tip,text,tint)
    local r,g,b=UI.rgb(tint or "sky")
    tip:SetText(P.L(text),r,g,b,1,true)
end
function T.line(tip,text,tint)
    local r,g,b=UI.rgb(tint or "sub")
    tip:AddLine(P.L(text),r,g,b,true)
end
function T.pair(tip,label,value,tint)
    local r,g,b=UI.rgb("sub")
    local vr,vg,vb=UI.rgb(tint or "sky")
    tip:AddDoubleLine(P.L(label),P.L(value),r,g,b,vr,vg,vb)
end
function T.color(text,tint)
    return "|cff"..(UI.palette[tint] or UI.statColors[tint] or tint)..text.."|r"
end

-- Keep hover text cheap to build during redraws. Only split it when hovered.
-- The first line is the heading. A tab separates short label/value pairs.
function T.field(label,value,tint)
    return label.."\t"..(tint and value~="—" and T.color(value,tint) or value)
end
function T.action(text)
    return "|n|n"..T.color(text,"violet")
end
function T.text(tip,text,clickable)
    if (issecretvalue and issecretvalue(text)) or type(text)~="string" then return T.title(tip,text) end
    if not text:find("|n",1,true) and not text:find("\n",1,true) then
        return T.title(tip,text,clickable and "violet" or "sky")
    end
    local first=true
    for line in (text:gsub("|n","\n").."\n"):gmatch("([^\n]*)\n") do
        if first then
            T.title(tip,line)
            first=false
        else
            local label,value=line:match("^([^\t]+)\t(.+)$")
            if label then T.pair(tip,label,value)
            else T.line(tip,line~="" and line or " ") end
        end
    end
end
