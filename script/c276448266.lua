--Harpies' Pet Dragon (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Gana 300 ATK por cada "Harpie" en el campo
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(function(e) return 300*Duel.GetMatchingGroupCount(function(tc) return tc:IsFaceup() and tc:IsSetCard(SET_HARPIE) end,0,LOCATION_MZONE,LOCATION_MZONE,e:GetHandler()) end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_HARPIE}
