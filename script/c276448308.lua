--Speed Spell - Speed Fusion (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e1=Fusion.CreateSummonEff(c)
	e1:SetCondition(function(e,tp) return s.spd(tp)>=4 end)
	c:RegisterEffect(e1)
end

--Contadores de Velocidad del jugador p (los de su Speed World, en su Zona de Campo)
function s.spd(p)
	local fc=Duel.GetFieldCard(p,LOCATION_FZONE,0)
	return fc and fc:IsFaceup() and fc:GetCounter(0x91) or 0
end
