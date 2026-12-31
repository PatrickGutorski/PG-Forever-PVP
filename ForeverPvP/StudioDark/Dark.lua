local _,P=...
local D={key="studiodark"}
P.studio=D
D.title,D.displayTitle,D.caption,D.icon="StudioDark","Studio Dark","Original game fonts","Play"
-- Leave the font unset to follow Original, including localized client fonts.
D.width,D.height=1328,778
D.contextual,D.cityShopping,D.sessionRecap=true,true,true
function D.hudBackdrop(c,scene,height)
    local w=c.panelWidth
    D.ui.cover(c,{scene=scene},0,0,w,height,nil,nil,-8)
    c:rect(0,0,w,height,"shade",-7,.53)
    c:art("MapFade",0,0,w*.8,height,"dark",-6,.94):SetTexCoord(1,0,0,1)
end
D.palette={
    reputation="D6BAFF",bg="121620",card="1A202E",nav="0C101A",raised="21293A",track="333F57",hover="26304A",
    text="F1F4FF",sub="C7CFE2",dim="9AA9C5",accent="ACB4FF",active="2A3057",dark="0B1020",
    violet="C7C9FF",blue="79BDFF",red="FF879C",mint="63DEB7",gold="FFCA75",timerGold="FFD28C",
    line="283043",faint="191F2D",paper="232B47",soft="8E97EB",sky="DCE5FB",
    primary="6260DB",tab="37415C",inactive="626D86",winFill="143B36",lossFill="482537",shade="10162D",
}
