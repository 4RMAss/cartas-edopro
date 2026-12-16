--Tristan, Knight of the Underworld (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Mientras haya otro monstruo Zombi en el campo, gana 300 ATK
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetCondition(function(e)
		local c=e:GetHandler()
		return Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsRace(RACE_ZOMBIE) end,0,LOCATION_MZONE,LOCATION_MZONE,1,c)
	end)
	e1:SetValue(300)
	c:RegisterEffect(e1)
end
