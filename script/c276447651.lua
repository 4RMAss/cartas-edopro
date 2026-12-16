--Dark Paladin (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	Fusion.AddProcMix(c,true,true,46986414,78193831)
	--Gana 500 ATK por cada monstruo Dragón en el campo
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(function(e,c)
		return 500*Duel.GetMatchingGroupCount(function(tc) return tc:IsFaceup() and tc:IsRace(RACE_DRAGON) end,0,LOCATION_MZONE,LOCATION_MZONE,nil)
	end)
	c:RegisterEffect(e1)
end
s.listed_names={46986414,78193831}
