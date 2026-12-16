--The Spiritual Lord (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo si hay un monstruo "Arcana Force" de Nivel 5 o 6 en tu Cementerio
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(function(e,tp)
		return Duel.IsExistingMatchingCard(function(tc) return tc:IsSetCard(SET_ARCANA_FORCE) and tc:IsMonster() and tc:IsLevel(5,6) end,tp,LOCATION_GRAVE,0,1,nil)
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_ARCANA_FORCE}
