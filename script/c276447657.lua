--Thousand Dragon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Su nombre siempre es tratado como "Baby Dragon", en cualquier lugar (no puede ser negado)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE+EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e1:SetCode(EFFECT_ADD_CODE)
	e1:SetRange(LOCATION_ALL)
	e1:SetValue(88819587)
	c:RegisterEffect(e1)
end
s.listed_names={88819587}
