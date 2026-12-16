--Marshmallon (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--No puede ser destruido en batalla, salvo por monstruos Hada y Lanzador de Conjuros
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e1:SetValue(function(e,bc) return not (bc and bc:IsRace(RACE_FAIRY|RACE_SPELLCASTER)) end)
	c:RegisterEffect(e1)
end
