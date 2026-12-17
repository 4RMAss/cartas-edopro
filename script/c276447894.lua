--Defense Maiden (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--Mientras controles "Maiden in Love" boca arriba, el rival debe elegirla como objetivo de sus ataques
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_CANNOT_SELECT_BATTLE_TARGET)
	e1:SetRange(LOCATION_SZONE)
	e1:SetTargetRange(0,LOCATION_MZONE)
	e1:SetCondition(function(e) return Duel.IsExistingMatchingCard(s.mfilter,e:GetHandlerPlayer(),LOCATION_MZONE,0,1,nil) end)
	e1:SetValue(function(e,tc) return not s.mfilter(tc) end)
	c:RegisterEffect(e1)
	--ni pueden atacar directamente (tienen que elegir a "Maiden in Love")
	local e2=e1:Clone()
	e2:SetCode(EFFECT_CANNOT_DIRECT_ATTACK)
	e2:SetValue(1)
	c:RegisterEffect(e2)
end
s.listed_names={8445808,276448302}
function s.mfilter(c)
	return c:IsFaceup() and c:IsCode(8445808)
end
