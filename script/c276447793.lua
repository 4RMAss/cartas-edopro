--Mystic Baby Magician (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	c:EnableUnsummonable()
	--Solo puede ser invocado de Modo Especial con "Mystic Egg"
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(function(e,se) return se and (se:GetHandler():IsCode(511009182) or se:GetHandler():GetOriginalCode()==e:GetHandler():GetOriginalCode()) end)
	c:RegisterEffect(e0)
end
