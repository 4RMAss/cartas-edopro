--Buster Blader (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Gana 500 ATK por cada Dragón en el campo del rival
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(function(e) return 500*Duel.GetMatchingGroupCount(function(tc) return tc:IsFaceup() and tc:IsRace(RACE_DRAGON) end,e:GetHandlerPlayer(),0,LOCATION_MZONE,nil) end)
	c:RegisterEffect(e1)
end
